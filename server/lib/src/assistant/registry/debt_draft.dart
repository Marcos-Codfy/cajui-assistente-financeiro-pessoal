import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/registry/registry_args.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Lê dos argumentos da ferramenta uma dívida nova ou a versão corrigida de
/// uma que existe. As contas são do domínio; aqui só se decide o que a pessoa
/// disse e o que fica como estava.
final class DebtDraft {
  /// Cria o rascunho sobre os argumentos [args], visto de [today].
  const new(this.args, {required this.today});

  /// O que a ferramenta recebeu.
  final Map<String, Object?> args;

  /// Hoje.
  final LocalDate today;

  static const Map<String, DebtKind> _kinds = {
    'emprestimo': DebtKind.loan,
    'financiamento': DebtKind.financing,
    'pessoa': DebtKind.informal,
    'conta_atrasada': DebtKind.overdueBill,
    'rotativo': DebtKind.cardRevolving,
  };

  static const Map<DebtKind, String> _names = {
    DebtKind.loan: 'Empréstimo',
    DebtKind.financing: 'Financiamento',
    DebtKind.informal: 'Com uma pessoa',
    DebtKind.overdueBill: 'Conta atrasada',
    DebtKind.cardRevolving: 'Rotativo do cartão',
    DebtKind.cardInstallment: 'Parcela no cartão',
  };

  /// Os tipos, para a descrição da ferramenta.
  static List<String> get kinds => [..._kinds.keys];

  /// O nome do tipo para a pessoa ler.
  static String nameOf(DebtKind kind) => _names[kind]!;

  /// A dívida nova: pelo saldo, quando ele veio; senão, parcelada.
  Debt fresh({required String id, required String creditor}) {
    final balance = RegistryArgs.money(args, 'saldo_centavos');
    if (balance == null) return _freshInstallments(id, creditor);
    if (!balance.isPositive) {
      throw const ToolRefusal('"saldo_centavos" precisa ser maior que zero');
    }
    return _balanced(
      id: id,
      creditor: creditor,
      kind: _kind ?? DebtKind.overdueBill,
      balance: balance,
      monthly: RegistryArgs.money(args, 'valor_parcela_centavos') ?? Money.zero,
      dueDay: _dueDay ?? today.day,
      note: _note,
    );
  }

  Debt _freshInstallments(String id, String creditor) {
    final dueDay = RegistryArgs.requiredDay(args, 'dia_vencimento');
    final paid = RegistryArgs.count(args, 'parcelas_pagas') ?? 0;
    return _installments(
      id: id,
      creditor: creditor,
      kind: _kind ?? DebtKind.loan,
      amount: Money.fromCents(
        ToolArgs.positiveCents(args, 'valor_parcela_centavos'),
      ),
      total: RegistryArgs.requiredCount(args, 'total_parcelas', min: 1),
      paid: paid,
      dueDay: dueDay,
      firstMonth: _firstMonth(paid, dueDay),
      note: _note,
    );
  }

  /// A versão nova de [before]: o que não veio fica como estava.
  Debt revised(Debt before) => before.informedBalance == null
      ? _revisedInstallments(before)
      : _revisedBalance(before);

  Debt _revisedInstallments(Debt before) {
    if (args['saldo_centavos'] != null) {
      throw const ToolRefusal(
        'esta dívida é parcelada, e o saldo dela sai das parcelas: corrija as '
        'parcelas pagas, o total ou o valor',
      );
    }
    final paid = RegistryArgs.count(args, 'parcelas_pagas');
    final dueDay = _dueDay ?? before.dueDay;
    return _installments(
      id: before.id,
      creditor: _creditor ?? before.creditor,
      kind: _kind ?? before.kind,
      amount: args['valor_parcela_centavos'] == null
          ? before.installmentAmount
          : Money.fromCents(
              ToolArgs.positiveCents(args, 'valor_parcela_centavos'),
            ),
      total:
          RegistryArgs.count(args, 'total_parcelas', min: 1) ??
          before.totalInstallments,
      paid: paid ?? before.paidInstallments,
      dueDay: dueDay,
      // Mudar quantas foram pagas muda em que mês a primeira caiu; sem isso o
      // calendário continuaria contando as antigas.
      firstMonth: paid == null ? before.firstMonth : _firstMonth(paid, dueDay),
      note: _note ?? before.note,
    );
  }

  /// O saldo cai sozinho a cada vencimento (RN-1030): a versão nova parte do
  /// saldo de hoje, e não do que foi informado meses atrás.
  Debt _revisedBalance(Debt before) {
    if (args['total_parcelas'] != null || args['parcelas_pagas'] != null) {
      throw const ToolRefusal(
        'esta dívida é medida pelo saldo, e não por parcelas: corrija '
        '"saldo_centavos" ou "valor_parcela_centavos"',
      );
    }
    return _balanced(
      id: before.id,
      creditor: _creditor ?? before.creditor,
      kind: _kind ?? before.kind,
      balance:
          RegistryArgs.money(args, 'saldo_centavos') ??
          DebtCalendar.outstandingOn(before, today),
      monthly:
          RegistryArgs.money(args, 'valor_parcela_centavos') ??
          before.installmentAmount,
      dueDay: _dueDay ?? before.dueDay,
      note: _note ?? before.note,
    );
  }

  String? get _creditor =>
      RegistryArgs.name(args, 'credor', max: DeviceFact.maxText);

  String? get _note =>
      RegistryArgs.name(args, 'observacao', max: DeviceFact.maxText);

  int? get _dueDay => RegistryArgs.day(args, 'dia_vencimento');

  DebtKind? get _kind {
    final said = ToolArgs.text(args, 'tipo');
    if (said == null) return null;
    return _kinds[said] ??
        (throw ToolRefusal(
          'tipo de dívida desconhecido: "$said"; use ${kinds.join(', ')}',
        ));
  }

  /// O mês da primeira parcela, contando para trás a partir da próxima. Se o
  /// vencimento deste mês já chegou, a próxima é a do mês que vem (RN-531): o
  /// calendário conta a que vence hoje como paga.
  BudgetMonth _firstMonth(int paid, int dueDay) {
    final month = today.budgetMonth;
    final hasCome = !today.isBefore(month.dayClamped(dueDay));
    return (hasCome ? month.next : month).addMonths(-paid);
  }

  static Debt _installments({
    required String id,
    required String creditor,
    required DebtKind kind,
    required Money amount,
    required int total,
    required int paid,
    required int dueDay,
    required BudgetMonth firstMonth,
    required String? note,
  }) =>
      Debt.create(
        id: id,
        creditor: creditor,
        kind: kind,
        installmentAmount: amount,
        totalInstallments: total,
        paidInstallments: paid,
        dueDay: dueDay,
        firstMonth: firstMonth,
        note: note,
      ).valueOrNull ??
      (throw ToolRefusal(
        '$paid parcelas pagas não cabem em $total: confira com a pessoa',
      ));

  Debt _balanced({
    required String id,
    required String creditor,
    required DebtKind kind,
    required Money balance,
    required Money monthly,
    required int dueDay,
    required String? note,
  }) => Debt.withBalance(
    id: id,
    creditor: creditor,
    kind: kind,
    balance: balance,
    monthlyPayment: monthly,
    dueDay: dueDay,
    informedOn: today,
    note: note,
  ).valueOrNull!;
}
