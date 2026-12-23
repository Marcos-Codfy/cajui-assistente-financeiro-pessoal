import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/registry/card_registry.dart';
import 'package:server/src/assistant/registry/change_lines.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/registry/registry_args.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Parcela de compra que começou antes do app (RN-351): "comprei uma TV no
/// cartão em 10 vezes e já paguei 3".
///
/// Compra feita agora não passa por aqui: ela é uma despesa parcelada, e as
/// parcelas saem do próprio lançamento. Cadastrar as duas contaria em dobro.
final class InstallmentRegistry {
  /// Cria o cadastro sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  CardRegistry get _cards => CardRegistry(writer);

  /// As parcelas que ainda estão no cadastro.
  ItemFinder<Debt> get active => ItemFinder(
    [
      for (final debt in writer.finances.debts)
        if (debt.kind == DebtKind.cardInstallment) debt,
    ],
    what: 'parcela',
    idOf: (debt) => debt.id,
    nameOf: (debt) => debt.creditor,
  );

  /// Propõe a parcela nova de [args].
  Proposal register(Map<String, Object?> args) {
    final id = writer.newId('divida');
    final debt = _new(args, id);
    final card = _cardOf(debt);
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.save,
      title: 'Parcela no cartão',
      lines: ChangeLines.all(_fields(debt)),
      question:
          '${debt.creditor} no ${card.name}: parcela ${_position(debt)} na '
          'próxima fatura, ${PlainMoney.of(debt.installmentAmount)} por mês. '
          'Posso guardar?',
      commit: () => _save(_new(args, id), 'installmentSaved'),
    );
  }

  /// Propõe a correção da parcela de [args].
  Proposal correct(Map<String, Object?> args) {
    final before = active.find(ToolArgs.required(args, 'parcela_id'));
    final after = _corrected(args, before);
    final lines = ChangeLines.between(_fields(before), _fields(after));
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.correct,
      title: 'Corrigir a parcela ${before.creditor}',
      lines: lines,
      question:
          '${before.creditor}: ${ChangeLines.spoken(lines)}. Posso corrigir?',
      commit: () => _save(
        _corrected(args, active.find(before.id)),
        'installmentCorrected',
      ),
    );
  }

  Future<AssistantAction> _save(Debt debt, String kind) async {
    await writer.debt(debt);
    return AssistantAction.told(
      kind: kind,
      id: debt.id,
      label: '${debt.creditor}, parcela ${_position(debt)}',
      amountCents: debt.installmentAmount.cents,
    );
  }

  Debt _new(Map<String, Object?> args, String id) {
    final name = RegistryArgs.requiredName(
      args,
      'descricao',
      max: DeviceFact.maxText,
    );
    final total = RegistryArgs.requiredCount(args, 'total_parcelas', min: 1);
    final next =
        _next(args) ??
        (throw const ToolRefusal(
          'falta "proxima_parcela" ou "parcelas_pagas": pergunte à pessoa '
          'quantas já foram pagas',
        ));
    return _placed(
      id: id,
      name: name,
      card: _cards.active.find(ToolArgs.required(args, 'cartao_id')),
      amount: Money.fromCents(
        ToolArgs.positiveCents(args, 'valor_parcela_centavos'),
      ),
      total: total,
      next: next,
    );
  }

  Debt _corrected(Map<String, Object?> args, Debt before) {
    final said = ToolArgs.text(args, 'cartao_id');
    final card = said == null ? _cardOf(before) : _cards.active.find(said);
    final placed = _placed(
      id: before.id,
      name:
          RegistryArgs.name(args, 'descricao', max: DeviceFact.maxText) ??
          before.creditor,
      card: card,
      amount: args['valor_parcela_centavos'] == null
          ? before.installmentAmount
          : Money.fromCents(
              ToolArgs.positiveCents(args, 'valor_parcela_centavos'),
            ),
      total:
          RegistryArgs.count(args, 'total_parcelas', min: 1) ??
          before.totalInstallments,
      next: _next(args) ?? _nextOf(before),
      note: before.note,
    );
    // O valor para quitar continua valendo; o cartão é o escolhido agora.
    return placed.keepingFrom(before).withCard(card.id);
  }

  /// A parcela no calendário do cartão: a de número [next] vem na próxima
  /// fatura (RN-351).
  Debt _placed({
    required String id,
    required String name,
    required CreditCard card,
    required Money amount,
    required int total,
    required int next,
    String? note,
  }) {
    if (next > total) {
      throw ToolRefusal(
        'a parcela $next não cabe em $total: confira com a pessoa quantas são '
        'e quantas já foram pagas',
      );
    }
    final placed = CardInstallmentInProgress.create(
      id: id,
      card: card,
      description: name,
      amount: amount,
      total: total,
      nextNumber: next,
      today: writer.today,
    ).valueOrNull!;
    return note == null ? placed : _noted(placed, note);
  }

  static Debt _noted(Debt placed, String note) => Debt.create(
    id: placed.id,
    creditor: placed.creditor,
    kind: placed.kind,
    installmentAmount: placed.installmentAmount,
    totalInstallments: placed.totalInstallments,
    paidInstallments: placed.paidInstallments,
    dueDay: placed.dueDay,
    firstMonth: placed.firstMonth,
    cardId: placed.cardId,
    note: note,
  ).valueOrNull!;

  /// "Já paguei 3" quer dizer que a próxima é a 4.
  static int? _next(Map<String, Object?> args) {
    final next = RegistryArgs.count(args, 'proxima_parcela', min: 1);
    final paid = RegistryArgs.count(args, 'parcelas_pagas');
    return next ?? (paid == null ? null : paid + 1);
  }

  CreditCard _cardOf(Debt debt) => _cards.active.find('${debt.cardId}');

  int _nextOf(Debt debt) => CardInstallmentInProgress.nextNumberOf(
    debt,
    card: _cardOf(debt),
    today: writer.today,
  );

  String _position(Debt debt) =>
      '${_nextOf(debt)} de ${debt.totalInstallments}';

  Map<String, String> _fields(Debt debt) => {
    'Compra': debt.creditor,
    'Cartão': _cardOf(debt).name,
    'Valor da parcela': PlainMoney.of(debt.installmentAmount),
    'Próxima fatura': 'parcela ${_position(debt)}',
  };
}
