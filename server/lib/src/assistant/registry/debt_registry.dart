import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/registry/change_lines.dart';
import 'package:server/src/assistant/registry/debt_draft.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/registry/registry_args.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Cadastrar e corrigir dívidas pela conversa: a parcelada e a que se mede
/// pelo saldo (RN-1173).
final class DebtRegistry {
  /// Cria o cadastro sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  /// As dívidas do cadastro. A parcela de cartão tem ferramenta própria: ela
  /// se cobra na fatura (RN-521).
  ItemFinder<Debt> get active => ItemFinder(
    [
      for (final debt in writer.finances.debts)
        if (debt.kind != DebtKind.cardInstallment) debt,
    ],
    what: 'dívida',
    idOf: (debt) => debt.id,
    nameOf: (debt) => debt.creditor,
  );

  /// Propõe a dívida nova de [args].
  Proposal register(Map<String, Object?> args) {
    final id = writer.newId('divida');
    final debt = _new(args, id);
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.save,
      title: 'Dívida nova',
      lines: ChangeLines.all(_fields(debt)),
      question: '${debt.creditor}: ${_summary(debt)}. Posso guardar?',
      commit: () => _save(_new(args, id), 'debtSaved'),
    );
  }

  /// Propõe a correção da dívida de [args].
  Proposal correct(Map<String, Object?> args) {
    final before = active.find(ToolArgs.required(args, 'divida_id'));
    final after = _corrected(args, before);
    final lines = ChangeLines.between(_fields(before), _fields(after));
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.correct,
      title: 'Corrigir a dívida ${before.creditor}',
      lines: lines,
      question:
          '${before.creditor}: ${ChangeLines.spoken(lines)}. Posso corrigir?',
      commit: () =>
          _save(_corrected(args, active.find(before.id)), 'debtCorrected'),
    );
  }

  Future<AssistantAction> _save(Debt debt, String kind) async {
    await writer.debt(debt);
    return AssistantAction.told(
      kind: kind,
      id: debt.id,
      label: debt.creditor,
      amountCents: (debt.informedBalance ?? debt.installmentAmount).cents,
    );
  }

  Debt _new(Map<String, Object?> args, String id) {
    final creditor = RegistryArgs.requiredName(
      args,
      'credor',
      max: DeviceFact.maxText,
    );
    if (active.sameName(creditor) case final same?) {
      throw ToolRefusal(
        'já existe a dívida ${same.creditor} (${same.id}); use '
        'corrigir_divida, ou peça à pessoa um nome diferente',
      );
    }
    return DebtDraft(
      args,
      today: writer.today,
    ).fresh(id: id, creditor: creditor);
  }

  Debt _corrected(Map<String, Object?> args, Debt before) {
    final revised = DebtDraft(args, today: writer.today).revised(before);
    // O cartão e o valor para quitar são da dívida, e não do que se corrige.
    final kept = revised.keepingFrom(before);
    final payoff = RegistryArgs.money(args, 'valor_para_quitar_centavos');
    if (payoff == null) return kept;
    return kept.withPayoffQuote(
      PayoffQuote(amount: payoff, quotedOn: writer.today),
    );
  }

  static String _summary(Debt debt) {
    final amount = PlainMoney.of(debt.installmentAmount);
    if (debt.informedBalance case final balance?) {
      final monthly = debt.installmentAmount.isZero
          ? 'sem parcela definida'
          : 'pagando $amount por mês';
      return 'saldo de ${PlainMoney.of(balance)}, $monthly';
    }
    return '$amount por mês, ${debt.paidInstallments} de '
        '${debt.totalInstallments} pagas, vence no dia ${debt.dueDay}';
  }

  /// Os campos, com as parcelas contadas até hoje: o calendário anda sozinho
  /// (RN-1030), e a versão guardada pode ser de meses atrás.
  Map<String, String> _fields(Debt stored) {
    final debt = DebtCalendar.asOf(stored, writer.today);
    // Dívida só pelo saldo não tem parcela: mostrar "R$ 0,00" e um dia de
    // vencimento diria à pessoa algo que ela não informou.
    final hasInstallment = debt.installmentAmount > Money.zero;
    return {
      'Credor': debt.creditor,
      'Tipo': DebtDraft.nameOf(debt.kind),
      if (debt.informedBalance case final balance?)
        'Saldo': PlainMoney.of(balance),
      if (hasInstallment)
        'Valor da parcela': PlainMoney.of(debt.installmentAmount),
      if (debt.informedBalance == null) ...{
        'Parcelas pagas':
            '${debt.paidInstallments} de ${debt.totalInstallments}',
        'Termina em': _month(debt.payoffForecast),
      },
      if (hasInstallment) 'Vencimento': 'dia ${debt.dueDay}',
      if (debt.payoffQuote case final quote?)
        'Para quitar hoje': PlainMoney.of(quote.amount),
      'Observação': ?debt.note,
    };
  }

  static String _month(BudgetMonth month) =>
      '${CalendarWords.month(month)} de ${month.year}';
}
