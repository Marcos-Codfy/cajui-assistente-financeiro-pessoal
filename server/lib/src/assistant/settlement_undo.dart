import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Desfaz o pagamento de uma fatura: ela volta para "Falta pagar" e o
/// dinheiro volta para o saldo.
///
/// O pagamento de fatura não é lançamento (as compras já foram lançadas uma a
/// uma), e por isso não se desfaz pelo cancelamento comum.
final class SettlementUndo {
  /// Cria o desfazer sobre [writer].
  const new(this.writer);

  /// Quem grava.
  final MoneyFactWriter writer;

  static const _prefix = 'ia-fatura-';

  /// Se [id] é de um pagamento de fatura.
  bool owns(String id) =>
      id.startsWith(_prefix) || _standing.any((each) => each.id == id);

  List<Settlement> get _standing =>
      ServerFinances.of(writer.state).money.settlements;

  /// Desfaz o pagamento [id].
  Future<ToolOutcome> cancel(String id) async {
    final paid = _standing.where((each) => each.id == id).firstOrNull;
    if (paid == null) {
      throw const ToolRefusal('esse pagamento de fatura já foi desfeito');
    }
    await writer.keep(SettlementUndone(id));
    final card = writer.state.cards[paid.cardId]?.name ?? 'cartão';
    return ToolOutcome.done(
      {'ok': true, 'id': id, 'pagamento_desfeito': 'Fatura $card'},
      action: AssistantAction.told(
        kind: 'paymentUndone',
        id: id,
        label: 'Fatura $card',
        amountCents: paid.amount.cents,
      ),
    );
  }
}
