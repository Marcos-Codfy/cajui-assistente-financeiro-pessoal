import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_actions.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// O saldo real pela conversa (ADR-034): "tenho 2 mil no banco" e "paguei a
/// luz". São os mesmos passos de "Meu dinheiro" no celular, com os mesmos
/// fatos, para o número ser um só.
final class BalanceActions {
  /// Cria as ações, que gravam por [writer] e lançam por [entries].
  const new({required this.writer, required this.entries});

  /// Quem grava os fatos.
  final MoneyFactWriter writer;

  /// Quem lança o gasto do pagamento.
  final AssistantActions entries;

  static const _debtCategory = 'debt-installment';
  static const _titheCategory = 'fixed-other';

  Finances get _finances => ServerFinances.of(writer.state);

  /// Guarda o saldo do banco dito em [args] (RN-1131).
  Future<ToolOutcome> inform(Map<String, Object?> args) async {
    final cents = ToolArgs.integer(args, 'valor_centavos');
    if (cents == null) {
      throw const ToolRefusal('falta o saldo, em centavos ("valor_centavos")');
    }
    final today = writer.clock.today();
    final finances = _finances;
    final anchor = BalanceAnchor(
      amount: Money.fromCents(cents),
      on: today,
      covered: finances.movementsOn(today),
      definedAt: writer.stampAfter(finances.money.anchor?.definedAt),
    );
    await writer.keep(BalanceInformed(anchor));
    return ToolOutcome.done(
      {'ok': true, ..._after()},
      action: AssistantAction.told(
        kind: 'balance',
        id: 'balance-$today',
        label: 'Saldo do banco informado',
        amountCents: cents,
      ),
    );
  }

  /// Marca como paga a conta de [args] (RN-1133). Com `lancamento_id`, o
  /// gasto já estava lançado e só é ligado à conta (RN-1135).
  Future<ToolOutcome> pay(Map<String, Object?> args) async {
    final today = writer.clock.today();
    final item = _openOf(ToolArgs.required(args, 'conta_id'), today);
    final amount = args['valor_centavos'] == null
        ? item.open
        : Money.fromCents(ToolArgs.positiveCents(args, 'valor_centavos'));
    final on = ToolArgs.date(args, 'data') ?? today;
    final existing = ToolArgs.text(args, 'lancamento_id');
    if (item.kind == ObligationKind.statement) {
      return await _settle(item, amount, on, today);
    }
    if (existing != null) return await _confirm(item, existing);
    return await _spend(item, amount, on, args);
  }

  Obligation _openOf(String key, LocalDate today) {
    final money = _finances.moneyOn(today);
    for (final item in money.obligations) {
      if (item.key != key) continue;
      if (item.open.isPositive) return item;
      throw ToolRefusal('${item.name} já está paga; nada foi gravado');
    }
    throw const ToolRefusal(
      'conta não encontrada: use um "conta_id" de contas_a_pagar',
    );
  }

  /// A fatura: as compras já foram lançadas uma a uma, e o que sai agora é
  /// só o dinheiro (RN-340).
  Future<ToolOutcome> _settle(
    Obligation item,
    Money amount,
    LocalDate on,
    LocalDate today,
  ) async {
    if (on.isAfter(today)) {
      throw const ToolRefusal('a data do pagamento ainda não chegou');
    }
    final settlement = Settlement(
      id: writer.newId('fatura'),
      cardId: item.id,
      dueMonth: item.month,
      amount: amount,
      paidOn: on,
    );
    await writer.settle(settlement);
    return ToolOutcome.done(
      {..._paid(item, amount), 'pagamento_id': settlement.id},
      action: AssistantAction.told(
        kind: 'settled',
        id: settlement.id,
        label: 'Fatura ${item.name}',
        amountCents: amount.cents,
      ),
    );
  }

  Future<ToolOutcome> _confirm(Obligation item, String entryId) async {
    final entry = writer.state.entryOf(entryId);
    if (entry == null) {
      throw const ToolRefusal('não há lançamento com esse "lancamento_id"');
    }
    await _link(item, entryId, isOwn: false);
    return ToolOutcome.done(
      _paid(item, entry.amount),
      action: AssistantAction.told(
        kind: 'linked',
        id: entryId,
        label: item.name,
        amountCents: entry.amount.cents,
      ),
    );
  }

  Future<ToolOutcome> _spend(
    Obligation item,
    Money amount,
    LocalDate on,
    Map<String, Object?> args,
  ) async {
    final recorded = await entries.record({
      'categoria_id': _categoryOf(item),
      'categoria_dita': true,
      'descricao': item.name,
      'valor_centavos': amount.cents,
      'forma': ?args['forma'],
      'data': '$on',
      'repetido': ?args['repetido'],
    });
    await _link(item, recorded.action!.id, isOwn: true);
    return ToolOutcome.done({
      ...recorded.result,
      ..._paid(item, amount),
    }, action: recorded.action);
  }

  Future<void> _link(Obligation item, String entryId, {required bool isOwn}) =>
      writer.keep(
        BillLinked(
          BillPayment(
            billId: item.id,
            month: item.month,
            entryId: entryId,
            isOwn: isOwn,
          ),
          definedAt: writer.stampAfter(null),
        ),
      );

  String _categoryOf(Obligation item) => switch (item.kind) {
    ObligationKind.debt => _debtCategory,
    ObligationKind.tithe => _titheCategory,
    ObligationKind.bill || ObligationKind.statement =>
      _finances
              .planFor(item.month)
              .lines
              .where((line) => line.id == item.id)
              .firstOrNull
              ?.categoryId ??
          _titheCategory,
  };

  Map<String, Object?> _paid(Obligation item, Money amount) => {
    'ok': true,
    'conta_paga': item.name,
    'pago': MoneyFormat.brl(amount),
    ..._after(),
  };

  /// Como ficou o dinheiro, para a resposta já dizer o saldo novo.
  Map<String, Object?> _after() {
    final money = _finances.moneyOn(writer.clock.today());
    return {
      'saldo_agora': MoneyFormat.brl(money.balance.amount),
      'falta_pagar': MoneyFormat.brl(money.toPay),
      'depois_de_pagar_tudo': MoneyFormat.brl(money.afterBills),
    };
  }
}
