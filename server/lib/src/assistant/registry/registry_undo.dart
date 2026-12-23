import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// Desfaz a última mudança de um item do cadastro: devolve o que foi apagado,
/// ou volta à versão de antes da correção.
///
/// Sai dos próprios fatos, e não de uma lembrança da conversa: funciona
/// depois de reiniciar o servidor e também para o que foi mudado no celular.
final class RegistryUndo {
  /// Cria o desfazer sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  static const _nothing =
      'não há versão anterior para voltar: este item só foi cadastrado. Para '
      'tirá-lo, use apagar_cadastro';

  /// Desfaz a última mudança do item de [args].
  Future<ToolOutcome> undo(Map<String, Object?> args) async {
    final id = ToolArgs.required(args, 'id');
    final (itemId, label) = switch (RegistryItem.parse(args)) {
      RegistryItem.card => await _card(id),
      RegistryItem.installment || RegistryItem.debt => await _debt(id),
      RegistryItem.fixedBill => await _bill(id),
    };
    return ToolOutcome.done(
      {'ok': true, 'id': itemId, 'desfeito': label},
      action: AssistantAction.told(
        kind: 'registryUndone',
        id: itemId,
        label: label,
        amountCents: 0,
      ),
    );
  }

  Future<(String, String)> _card(String wanted) async {
    final card = ItemFinder(
      [...writer.state.cards.values],
      what: 'cartão',
      idOf: (card) => card.id,
      nameOf: (card) => card.name,
    ).find(wanted);
    if (writer.finances.money.retiredCardIds.contains(card.id)) {
      await writer.retire(RetiredKind.card, card.id, isRestored: true);
      return (card.id, card.name);
    }
    final before = _cardBefore(card);
    await writer.card(before);
    return (before.id, before.name);
  }

  /// A versão anterior sai do registro, porque a projeção só guarda a última.
  CreditCard _cardBefore(CreditCard card) {
    final now = CatalogVersion.signatureOf(CardCodec.encodeCard(card));
    final older = [
      for (final event in writer.facts.store.events)
        if (event.type == LedgerState.cardDefined &&
            event.payload['id'] == card.id &&
            CatalogVersion.signatureOf(event.payload) != now)
          event.payload,
    ];
    if (older.isEmpty) throw const ToolRefusal(_nothing);
    return CardCodec.decodeCard(older.last);
  }

  Future<(String, String)> _debt(String wanted) async {
    final versions = writer.debtVersions;
    final debt = ItemFinder(
      DebtVersions.of(versions).current,
      what: 'dívida ou parcela',
      idOf: (debt) => debt.id,
      nameOf: (debt) => debt.creditor,
    ).find(wanted);
    final money = writer.finances.money;
    if (money.retiredCardIds.contains(debt.cardId)) {
      throw const ToolRefusal(
        'o cartão desta parcela foi apagado: devolva o cartão, e ela volta '
        'junto',
      );
    }
    if (money.retiredDebtIds.contains(debt.id)) {
      await writer.retire(RetiredKind.debt, debt.id, isRestored: true);
      return (debt.id, debt.creditor);
    }
    final older = [
      for (final version in versions)
        if (version.id == debt.id && debt.isNewerThan(version)) version,
    ];
    if (older.isEmpty) throw const ToolRefusal(_nothing);
    final before = older.reduce((a, b) => a.isNewerThan(b) ? a : b);
    await writer.debt(before);
    return (before.id, before.creditor);
  }

  /// A conta volta a ser como estava no plano mais novo em que era diferente
  /// (ou em que ainda existia), dentro do plano de agora.
  Future<(String, String)> _bill(String wanted) async {
    final plan = writer.finances.plan;
    final older = [...writer.finances.plans]
      ..sort((a, b) => a.isNewerThan(b) ? -1 : 1);
    final lines = [
      for (final past in older)
        for (final line in past.lines)
          if (line.group != LineGroup.dayToDay) line,
    ];
    final newest = {for (final line in lines.reversed) line.id: line};
    final line = ItemFinder(
      [...newest.values],
      what: 'conta fixa',
      idOf: (line) => line.id,
      nameOf: (line) => line.name,
    ).find(wanted);
    final now = plan.lines.where((each) => each.id == line.id).firstOrNull;
    final before = lines
        .where((each) => each.id == line.id && !_same(each, now))
        .firstOrNull;
    if (before == null) throw const ToolRefusal(_nothing);
    await writer.plan(plan.withLine(before));
    return (before.id, before.name);
  }

  static bool _same(BudgetLine line, BudgetLine? other) =>
      other != null &&
      line.name == other.name &&
      line.amount == other.amount &&
      line.group == other.group &&
      line.categoryId == other.categoryId &&
      line.paymentMethodId == other.paymentMethodId &&
      line.note == other.note &&
      line.dueDay == other.dueDay;
}
