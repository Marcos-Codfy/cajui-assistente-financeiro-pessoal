import 'package:domain/src/balance/cash_movements.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/money/money.dart';

/// Acha o lançamento que parece ser o pagamento de uma conta (RN-1135).
///
/// O extrato costuma trazer o aluguel antes de a pessoa tocar em "Paguei".
/// Lançar outro descontaria duas vezes; por isso o app pergunta se é aquele.
/// Nunca decide sozinho.
final class LikelyPayment {
  /// Procura entre [entries], menos os de [linked], que já pagaram algo.
  new(Iterable<Entry> entries, Set<String> linked)
    : _free = [
        for (final entry in entries)
          if (!linked.contains(entry.id)) entry,
      ];

  /// Quanto o valor pode fugir do previsto: conta de luz varia.
  static const _tolerancePercent = 15;

  final List<Entry> _free;

  /// O lançamento de [categoryId] em [month] com valor mais perto de
  /// [amount]. Cada um serve a uma conta só.
  String? take({
    required String categoryId,
    required BudgetMonth month,
    required Money amount,
  }) {
    Entry? best;
    for (final entry in _free) {
      if (entry.categoryId != categoryId) continue;
      if (!month.contains(entry.occurredOn) || !_near(entry, amount)) continue;
      if (best == null || _gap(entry, amount) < _gap(best, amount)) {
        best = entry;
      }
    }
    if (best != null) _free.remove(best);
    return best?.id;
  }

  static int _gap(Entry entry, Money amount) =>
      (CashMovements.paidNow(entry).cents - amount.cents).abs();

  static bool _near(Entry entry, Money amount) =>
      CashMovements.paidNow(entry).isPositive &&
      _gap(entry, amount) * 100 <= amount.cents * _tolerancePercent;
}
