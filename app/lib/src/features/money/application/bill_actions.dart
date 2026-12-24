import 'package:cajui/src/core/feedback/undo_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/money/application/money_service.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Paguei" com um toque só: o valor da conta, por Pix, hoje, com Desfazer.
///
/// Outro valor, outro dia ou outra forma ficam na tela de pagamento, a um
/// toque no corpo da linha.
class BillActions {
  /// Cria as ações sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o livro, o relógio e os casos de uso.
  final Ref ref;

  static const _method = 'pix';

  /// Se dá para pagar [item] sem perguntar nada. Quando já existe um
  /// lançamento parecido, só a pessoa sabe se é o pagamento (RN-1135), e
  /// lançar de novo tiraria o dinheiro duas vezes.
  static bool isOneTap(Obligation item) => item.likelyEntryId == null;

  /// Paga [item] e oferece desfazer. Falso quando uma regra recusou.
  Future<bool> pay(Obligation item) async {
    final service = ref.read(moneyServiceProvider);
    final undo = ref.read(undoProvider.notifier);
    final book = await ref.read(ledgerProvider.future);
    final result = await service.pay(
      item,
      amount: item.open,
      method: book.methodOf(_method),
      on: ref.read(clockProvider).today(),
    );
    if (result.failureOrNull != null) return false;
    undo.offer('${item.name}: paga', () => service.undo(item));
    return true;
  }

  /// Devolve [item] para "falta pagar".
  Future<void> undo(Obligation item) =>
      ref.read(moneyServiceProvider).undo(item);
}

/// As ações sobre uma conta do mês.
final billActionsProvider = Provider<BillActions>(BillActions.new);
