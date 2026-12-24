import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/payment_choice.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/registry/change_lines.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/registry/registry_args.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Cadastrar e corrigir contas fixas e assinaturas pela conversa (RN-1173).
///
/// A conta fixa é uma linha do plano do mês, e o plano se grava inteiro.
/// Por isso cada gravação parte do plano **de agora**, e só a linha muda: o
/// salário, o dízimo e as outras contas ficam como estão.
final class FixedBillRegistry {
  /// Cria o cadastro sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  /// O teto de linhas do plano, o mesmo do contrato.
  static const maxLines = 80;

  static const Map<String, LineGroup> _groups = {
    'conta_fixa': LineGroup.fixedBill,
    'assinatura': LineGroup.subscription,
  };

  /// As contas fixas e assinaturas. O orçamento do dia a dia também é linha
  /// do plano, e não é conta que se paga.
  ItemFinder<BudgetLine> get active => ItemFinder(
    [
      for (final line in writer.finances.plan.lines)
        if (line.group != LineGroup.dayToDay) line,
    ],
    what: 'conta fixa',
    idOf: (line) => line.id,
    nameOf: (line) => line.name,
  );

  /// Propõe a conta nova de [args].
  Proposal register(Map<String, Object?> args) {
    final id = writer.newId('conta');
    final line = _new(args, id);
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.save,
      title: line.group == LineGroup.subscription
          ? 'Assinatura nova'
          : 'Conta fixa nova',
      lines: ChangeLines.all(_fields(line)),
      question:
          '${line.name}, ${PlainMoney.of(line.amount)} por mês, vence no dia '
          '${line.dueDay}. Posso guardar?',
      commit: () => _save(_new(args, id), 'billSaved'),
    );
  }

  /// Propõe a correção da conta de [args].
  Proposal correct(Map<String, Object?> args) {
    final before = active.find(ToolArgs.required(args, 'conta_fixa_id'));
    final after = _corrected(args, before);
    final lines = ChangeLines.between(_fields(before), _fields(after));
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.correct,
      title: 'Corrigir a conta ${before.name}',
      lines: lines,
      question: '${before.name}: ${ChangeLines.spoken(lines)}. Posso corrigir?',
      commit: () =>
          _save(_corrected(args, active.find(before.id)), 'billCorrected'),
    );
  }

  Future<AssistantAction> _save(BudgetLine line, String kind) async {
    await writer.plan(writer.finances.plan.withLine(line));
    return AssistantAction.told(
      kind: kind,
      id: line.id,
      label: line.name,
      amountCents: line.amount.cents,
    );
  }

  BudgetLine _new(Map<String, Object?> args, String id) {
    final name = RegistryArgs.requiredName(
      args,
      'nome',
      max: BudgetPlanCodec.maxName,
    );
    if (active.sameName(name) case final same?) {
      throw ToolRefusal(
        'já existe a conta ${same.name} (${same.id}); para mudar algo nela, '
        'use corrigir_conta_fixa',
      );
    }
    if (writer.finances.plan.lines.length >= maxLines) {
      throw const ToolRefusal('o plano já tem o máximo de $maxLines linhas');
    }
    final category = _category(ToolArgs.required(args, 'categoria_id'));
    return _line(
      id: id,
      name: name,
      cents: ToolArgs.positiveCents(args, 'valor_centavos'),
      group: _group(args) ?? LineGroup.fixedBill,
      category: category,
      methodId: _method(args, category),
      note: null,
      dueDay: RegistryArgs.requiredDay(args, 'dia_vencimento'),
    );
  }

  BudgetLine _corrected(Map<String, Object?> args, BudgetLine before) {
    final said = ToolArgs.text(args, 'categoria_id');
    final category = _category(said ?? before.categoryId);
    return _line(
      id: before.id,
      name:
          RegistryArgs.name(args, 'nome', max: BudgetPlanCodec.maxName) ??
          before.name,
      cents: args['valor_centavos'] == null
          ? before.amount.cents
          : ToolArgs.positiveCents(args, 'valor_centavos'),
      group: _group(args) ?? before.group,
      category: category,
      methodId: _method(args, category) ?? before.paymentMethodId,
      note: before.note,
      dueDay: RegistryArgs.day(args, 'dia_vencimento') ?? before.dueDay,
    );
  }

  static BudgetLine _line({
    required String id,
    required String name,
    required int cents,
    required LineGroup group,
    required Category category,
    required String? methodId,
    required String? note,
    required int? dueDay,
  }) => BudgetLine.create(
    id: id,
    name: name,
    amount: Money.fromCents(cents),
    group: group,
    categoryId: category.id,
    paymentMethodId: methodId,
    note: note,
    dueDay: dueDay,
  ).valueOrNull!;

  static LineGroup? _group(Map<String, Object?> args) {
    final said = ToolArgs.text(args, 'grupo');
    if (said == null) return null;
    return _groups[said] ??
        (throw ToolRefusal('"grupo" precisa ser ${_groups.keys.join(' ou ')}'));
  }

  Category _category(String id) =>
      writer.state.categories[id] ??
      (throw ToolRefusal(
        'categoria desconhecida: "$id"; use um destes ids: '
        '${writer.state.categories.keys.join(', ')}',
      ));

  String? _method(Map<String, Object?> args, Category category) {
    final said = ToolArgs.text(args, 'forma');
    if (said == null) return null;
    final choice = PaymentChoice.parse(
      said,
      cards: PaymentChoice.activeOf(writer.finances),
    );
    if (choice == null) {
      throw ToolRefusal('forma de pagamento desconhecida: "$said"');
    }
    if (choice.kind == PaymentMethodKind.mealVoucher &&
        !category.voucherEligible) {
      throw const ToolRefusal(
        'o vale alimentação só paga categoria de alimentação',
      );
    }
    return choice.id;
  }

  Map<String, String> _fields(BudgetLine line) => {
    'Conta': line.name,
    'Valor': PlainMoney.of(line.amount),
    'Vencimento': line.dueDay == null ? 'sem dia' : 'dia ${line.dueDay}',
    'Categoria':
        writer.state.categories[line.categoryId]?.name ?? line.categoryId,
    'Tipo': line.group == LineGroup.subscription ? 'Assinatura' : 'Conta fixa',
    if (line.paymentMethodId case final method?)
      'Forma': PaymentChoice.labelOf(method, writer.state.cards),
  };
}
