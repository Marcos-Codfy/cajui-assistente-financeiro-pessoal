import 'package:domain/src/balance/real_balance.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/day_range.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/coach/category_change.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender_amounts.dart';
import 'package:meta/meta.dart';

/// O relatório de uma semana, de um mês ou de quaisquer dias (RN-1152): o que
/// entrou e saiu, onde se gastou e o que mudou em relação ao período
/// anterior.
///
/// É o mesmo para a tela e para a Juju. Ela explica, e não calcula.
@immutable
final class PeriodReport {
  const new _({
    required this.range,
    required this.cameIn,
    required this.wentOut,
    required this.spent,
    required this.spentBefore,
    required this.categories,
    required this.entries,
    required this.silentDays,
  });

  /// O relatório de [finances] em [range], visto de [today]: o que ainda não
  /// aconteceu não conta como dia sem lançamento.
  factory of(Finances finances, DayRange range, {required LocalDate today}) {
    final (cameIn, wentOut) = RealBalance.flowOver(range, finances.movements);
    final now = _byCategory(finances, range);
    final before = _byCategory(finances, range.before);
    final entries = [
      for (final entry in finances.entries)
        if (range.contains(entry.occurredOn)) entry,
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    return PeriodReport._(
      range: range,
      cameIn: cameIn,
      wentOut: wentOut,
      spent: _total(now),
      spentBefore: _total(before),
      categories: _changes(finances, now, before),
      entries: List.unmodifiable(entries),
      silentDays: _silent(range, entries, today),
    );
  }

  /// Os dias do relatório.
  final DayRange range;

  /// O dinheiro que entrou na conta.
  final Money cameIn;

  /// O dinheiro que saiu da conta, com faturas e metas.
  final Money wentOut;

  /// O que se gastou, com o que foi no cartão, cada moeda à parte (RN-111).
  final TenderAmounts spent;

  /// O mesmo, no período anterior.
  final TenderAmounts spentBefore;

  /// As categorias com gasto em dinheiro, da maior para a menor.
  final List<CategoryChange> categories;

  /// Os lançamentos, do maior para o menor.
  final List<Entry> entries;

  /// Os dias que já passaram sem nenhum lançamento. Pode ser um dia sem
  /// gasto ou um gasto esquecido, e o app não sabe qual (RN-824).
  final int silentDays;

  /// A categoria que mais subiu; nula quando nada subiu o bastante.
  CategoryChange? get biggestRise => _furthest((change) => change.rose);

  /// A categoria que mais caiu; nula quando nada caiu o bastante.
  CategoryChange? get biggestDrop =>
      _furthest((change) => change.isRelevant && !change.rose);

  CategoryChange? _furthest(bool Function(CategoryChange) test) {
    final found = categories.where(test);
    if (found.isEmpty) return null;
    return found.reduce(
      (a, b) => b.difference.cents.abs() > a.difference.cents.abs() ? b : a,
    );
  }

  /// O gasto de cada categoria nos dias de [range], já sem o que foi
  /// devolvido neles (RN-209).
  static Map<String, TenderAmounts> _byCategory(
    Finances finances,
    DayRange range,
  ) {
    final totals = <String, TenderAmounts>{};
    void add(String id, TenderAmounts amounts) =>
        totals[id] = (totals[id] ?? TenderAmounts.zero) + amounts;
    final categoryOf = <String, String>{};
    for (final entry in finances.entries) {
      categoryOf[entry.id] = entry.categoryId;
      if (!range.contains(entry.occurredOn)) continue;
      add(entry.categoryId, entry.spentIn(entry.occurredOn.budgetMonth));
    }
    for (final reversal in finances.reversals) {
      final id = categoryOf[reversal.entryId];
      if (id == null || !range.contains(reversal.occurredOn)) continue;
      final back = reversal.line;
      add(
        id,
        TenderAmounts.zero - TenderAmounts.single(back.tender, back.amount),
      );
    }
    return totals;
  }

  static TenderAmounts _total(Map<String, TenderAmounts> totals) =>
      totals.values.fold(TenderAmounts.zero, (sum, each) => sum + each);

  /// As categorias do período e as do anterior: a que zerou também conta
  /// história.
  static List<CategoryChange> _changes(
    Finances finances,
    Map<String, TenderAmounts> now,
    Map<String, TenderAmounts> before,
  ) {
    final changes = [
      for (final id in {...now.keys, ...before.keys})
        CategoryChange(
          categoryId: id,
          name: finances.categories[id]?.name ?? id,
          amount: now[id]?.cash ?? Money.zero,
          before: before[id]?.cash ?? Money.zero,
        ),
    ];
    return [
      for (final change in changes)
        if (change.amount.isPositive || change.before.isPositive) change,
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }

  static int _silent(DayRange range, List<Entry> entries, LocalDate today) {
    final last = range.end.isAfter(today) ? today : range.end;
    final passed = range.start.daysUntil(last) + 1;
    final spoken = {
      for (final entry in entries)
        if (!entry.occurredOn.isAfter(last)) entry.occurredOn,
    };
    return passed <= 0 ? 0 : passed - spoken.length;
  }
}
