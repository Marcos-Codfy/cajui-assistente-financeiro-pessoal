import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/registry/card_skins.dart';
import 'package:server/src/assistant/registry/change_lines.dart';
import 'package:server/src/assistant/registry/item_finder.dart';
import 'package:server/src/assistant/registry/registry_args.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Cadastrar e corrigir cartões pela conversa (RN-1173).
final class CardRegistry {
  /// Cria o cadastro sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final RegistryWriter writer;

  /// O teto do nome, o mesmo da rota de cartões.
  static const maxName = 40;

  /// Só os cartões ativos: o apagado continua no livro por causa das compras
  /// antigas, e não pode ser corrigido nem receber parcela.
  ItemFinder<CreditCard> get active => ItemFinder(
    writer.finances.money.cards,
    what: 'cartão',
    idOf: (card) => card.id,
    nameOf: (card) => card.name,
  );

  /// Propõe o cartão novo descrito em [args].
  Proposal register(Map<String, Object?> args) {
    final id = writer.newId('cartao');
    final card = _new(args, id);
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.save,
      title: 'Cartão novo',
      lines: ChangeLines.all(_fields(card)),
      question:
          'Cartão ${card.name}, fecha no dia ${card.closingDay} e vence no '
          'dia ${card.dueDay}. Posso guardar?',
      commit: () => _save(_new(args, id), 'cardSaved'),
    );
  }

  /// Propõe a correção do cartão de [args]; o que não veio fica como está.
  Proposal correct(Map<String, Object?> args) {
    final before = active.find(ToolArgs.required(args, 'cartao_id'));
    final after = _corrected(args, before);
    final lines = ChangeLines.between(_fields(before), _fields(after));
    return Proposal(
      id: writer.newId('proposta'),
      kind: ProposalKind.correct,
      title: 'Corrigir o cartão ${before.name}',
      lines: lines,
      question:
          'Cartão ${before.name}: ${ChangeLines.spoken(lines)}. Posso corrigir?',
      commit: () =>
          _save(_corrected(args, active.find(before.id)), 'cardCorrected'),
    );
  }

  Future<AssistantAction> _save(CreditCard card, String kind) async {
    await writer.card(card);
    return AssistantAction.told(
      kind: kind,
      id: card.id,
      label: card.name,
      amountCents: card.creditLimit?.cents ?? 0,
    );
  }

  CreditCard _new(Map<String, Object?> args, String id) {
    final name = RegistryArgs.requiredName(args, 'nome', max: maxName);
    if (active.sameName(name) case final same?) {
      throw ToolRefusal(
        'já existe o cartão ${same.name} (${same.id}); para mudar algo nele, '
        'use corrigir_cartao',
      );
    }
    return _card(
      id: id,
      name: name,
      closingDay: RegistryArgs.requiredDay(args, 'dia_fechamento'),
      dueDay: RegistryArgs.requiredDay(args, 'dia_vencimento'),
      limit: RegistryArgs.money(args, 'limite_centavos'),
      skin: _skin(args),
    );
  }

  static CreditCard _corrected(
    Map<String, Object?> args,
    CreditCard before,
  ) => _card(
    id: before.id,
    name: RegistryArgs.name(args, 'nome', max: maxName) ?? before.name,
    closingDay: RegistryArgs.day(args, 'dia_fechamento') ?? before.closingDay,
    dueDay: RegistryArgs.day(args, 'dia_vencimento') ?? before.dueDay,
    limit: RegistryArgs.money(args, 'limite_centavos') ?? before.creditLimit,
    skin: _skin(args) ?? before.skin,
  );

  /// Limite zero é "sem limite cadastrado": é como a pessoa o tira.
  static CreditCard _card({
    required String id,
    required String name,
    required int closingDay,
    required int dueDay,
    required Money? limit,
    required String? skin,
  }) => CreditCard.create(
    id: id,
    name: name,
    closingDay: closingDay,
    dueDay: dueDay,
    creditLimit: limit == null || limit.isZero ? null : limit,
    skin: skin,
  ).valueOrNull!;

  static String? _skin(Map<String, Object?> args) {
    final said = ToolArgs.text(args, 'cor');
    return said == null ? null : CardSkins.parse(said);
  }

  static Map<String, String> _fields(CreditCard card) => {
    'Nome': card.name,
    'Fechamento': 'dia ${card.closingDay}',
    'Vencimento': 'dia ${card.dueDay}',
    'Limite': switch (card.creditLimit) {
      final limit? => PlainMoney.of(limit),
      null => 'não informado',
    },
    if (card.skin case final skin?) 'Cor': CardSkins.nameOf(skin),
  };
}
