import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/registry/card_registry.dart';
import 'package:server/src/assistant/registry/debt_registry.dart';
import 'package:server/src/assistant/registry/fixed_bill_registry.dart';
import 'package:server/src/assistant/registry/installment_registry.dart';
import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';

/// Apagar cartão, parcela ou dívida, e encerrar conta fixa, pela conversa.
///
/// Nada se perde: apagar é mais um fato (RN-350), as compras antigas do
/// cartão continuam na história, e o desfazer devolve o item inteiro.
final class RegistryRemoval {
  /// Cria a remoção sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  /// Propõe tirar do cadastro o item de [args].
  Proposal propose(Map<String, Object?> args) {
    final id = ToolArgs.required(args, 'id');
    return switch (RegistryItem.parse(args)) {
      RegistryItem.card => _card(CardRegistry(writer).active.find(id)),
      RegistryItem.installment => _debt(
        InstallmentRegistry(writer).active.find(id),
        RegistryItem.installment,
      ),
      RegistryItem.debt => _debt(
        DebtRegistry(writer).active.find(id),
        RegistryItem.debt,
      ),
      RegistryItem.fixedBill => _bill(
        FixedBillRegistry(writer).active.find(id),
      ),
    };
  }

  Proposal _card(CreditCard card) {
    final installments = writer.finances.debts
        .where((debt) => debt.cardId == card.id)
        .length;
    final along = installments == 0
        ? ''
        : ', com ${installments == 1 ? 'a parcela' : 'as $installments parcelas'} dele';
    return _proposal(
      title: 'Apagar o cartão ${card.name}',
      lines: [
        (label: 'Cartão', value: card.name),
        if (installments > 0)
          (label: 'Parcelas que saem junto', value: '$installments'),
        (label: 'Compras já lançadas', value: 'continuam na história'),
      ],
      question: 'O cartão ${card.name} sai do cadastro$along. Posso apagar?',
      commit: () async {
        final current = CardRegistry(writer).active.find(card.id);
        await writer.retire(RetiredKind.card, current.id);
        return _done('cardRemoved', current.id, current.name, Money.zero);
      },
    );
  }

  Proposal _debt(Debt debt, RegistryItem item) {
    final isInstallment = item == RegistryItem.installment;
    final what = isInstallment ? 'parcela' : 'dívida';
    return _proposal(
      title: 'Apagar a $what ${debt.creditor}',
      lines: [
        (label: isInstallment ? 'Compra' : 'Credor', value: debt.creditor),
        (
          label: 'Ainda faltava',
          value: PlainMoney.of(DebtCalendar.outstandingOn(debt, writer.today)),
        ),
      ],
      question: 'A $what ${debt.creditor} sai do cadastro. Posso apagar?',
      commit: () async {
        final current = isInstallment
            ? InstallmentRegistry(writer).active.find(debt.id)
            : DebtRegistry(writer).active.find(debt.id);
        await writer.retire(RetiredKind.debt, current.id);
        return _done(
          isInstallment ? 'installmentRemoved' : 'debtRemoved',
          current.id,
          current.creditor,
          current.installmentAmount,
        );
      },
    );
  }

  Proposal _bill(BudgetLine line) => _proposal(
    title: 'Encerrar a conta ${line.name}',
    lines: [
      (label: 'Conta', value: line.name),
      (label: 'Valor', value: PlainMoney.of(line.amount)),
      (label: 'Pagamentos já feitos', value: 'continuam na história'),
    ],
    question:
        '${line.name}, de ${PlainMoney.of(line.amount)} por mês, sai das contas '
        'fixas a partir deste mês. Posso encerrar?',
    commit: () async {
      final current = FixedBillRegistry(writer).active.find(line.id);
      await writer.plan(writer.finances.plan.withoutLine(current.id));
      return _done('billRemoved', current.id, current.name, current.amount);
    },
  );

  Proposal _proposal({
    required String title,
    required List<ProposalLine> lines,
    required String question,
    required Future<AssistantAction> Function() commit,
  }) => Proposal(
    id: writer.newId('proposta'),
    kind: ProposalKind.remove,
    title: title,
    lines: lines,
    question: question,
    commit: commit,
  );

  static AssistantAction _done(
    String kind,
    String id,
    String label,
    Money amount,
  ) => AssistantAction.told(
    kind: kind,
    id: id,
    label: label,
    amountCents: amount.cents,
  );
}
