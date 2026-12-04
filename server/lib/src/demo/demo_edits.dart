import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/demo_turn.dart';
import 'package:server/src/demo/nlp/demo_slots.dart';
import 'package:server/src/demo/nlp/entry_matcher.dart';

/// Os pedidos que mexem num lançamento que já existe: corrigir, cancelar e
/// trocar a categoria.
///
/// Todos precisam do id. Quando a frase cita o lançamento ("cancela o
/// mercado de ontem", "o de 45 era 54"), a Juju lista o mês e escolhe o que
/// mais bate (`EntryMatcher`). Sem citação, é o último gasto que ela lançou
/// nesta conversa ou, sem ele, o mais recente da listagem — o mesmo caminho
/// que a descrição da ferramenta ensina ao modelo.
final class DemoEdits {
  /// Cria as edições sobre o último lançamento [lastEntryId], se houver.
  const new(this.lastEntryId);

  /// O último gasto lançado pela Juju nesta conversa.
  final String? lastEntryId;

  static const _none = 'Não achei lançamento neste mês para mexer.';
  static const _notFound =
      'Não achei esse lançamento neste mês. Diga como ele aparece em '
      'Lançamentos, por exemplo "cancela o mercado de ontem".';

  /// "era 15", "foi ontem", "o do mercado foi no débito".
  ChatReply correct(DemoTurn turn) {
    final slots = _slots(turn, DemoIntent.correct);
    return _onTarget(
      turn,
      slots,
      AssistantToolCatalog.correctEntry,
      (id) => {
        'id': id,
        'valor_centavos': ?slots.amount,
        'data': ?slots.isoDate,
        'forma': ?slots.payment,
      },
      _corrected,
    );
  }

  /// Diz só o que mudou: a ferramenta devolve vazio o que ficou como era.
  static String _corrected(Map<String, Object?> done) {
    final value = done['valor_centavos'];
    final date = done['data'];
    final changes = [
      if (value != null) 'agora é ${DemoText.money(value)}',
      if (date != null) 'no dia ${DemoText.shortDate(date)}',
    ];
    final what = 'Corrigi ${done['descricao']}';
    return changes.isEmpty ? '$what.' : '$what: ${changes.join(', ')}.';
  }

  /// "cancela o último", "apaga o Uber", "lancei duas vezes".
  ChatReply cancel(DemoTurn turn) => _onTarget(
    turn,
    _slots(turn, DemoIntent.cancel),
    AssistantToolCatalog.cancelEntry,
    (id) => {'id': id},
    (done) => done['recebimento_desfeito_centavos'] != null
        ? 'Desfiz a entrada de '
              '${DemoText.money(done['recebimento_desfeito_centavos'])}.'
        : 'Cancelei ${done['descricao']}. Saiu das contas do mês.',
  );

  /// "muda para farmácia", "coloca o Uber em lazer".
  ChatReply recategorize(DemoTurn turn) {
    final slots = _slots(turn, DemoIntent.recategorize);
    final category = slots.category;
    if (category == null) {
      return turn.say('Para qual categoria? Ex.: "muda para farmácia".');
    }
    return _onTarget(
      turn,
      slots,
      AssistantToolCatalog.recategorize,
      (id) => {'id': id, 'categoria_id': category.id},
      (done) => '${done['descricao']} agora está em ${done['categoria']}.',
    );
  }

  /// Pede [tool] sobre o lançamento certo e, com o resultado, responde com
  /// [said]. A recusa da ferramenta vai para a pessoa como veio.
  ChatReply _onTarget(
    DemoTurn turn,
    DemoSlots slots,
    String tool,
    Map<String, Object?> Function(String id) arguments,
    String Function(Map<String, Object?> done) said,
  ) {
    final done = turn.results[tool];
    if (done != null) {
      final refused = done['erro'];
      return turn.say(refused == null ? said(done) : 'Não deu: $refused.');
    }
    final matcher = EntryMatcher(turn.catalog, turn.today);
    final listed = _listed(turn);
    if (matcher.hasCue(slots.reference)) {
      if (listed == null) return _list(turn);
      final id = matcher.pick(slots.reference, listed);
      return id == null ? turn.say(_notFound) : turn.call(tool, arguments(id));
    }
    final id = lastEntryId ?? _latest(listed);
    if (id != null) return turn.call(tool, arguments(id));
    return listed == null ? _list(turn) : turn.say(_none);
  }

  static ChatReply _list(DemoTurn turn) =>
      turn.call(AssistantToolCatalog.listEntries, const {});

  /// Os lançamentos que a listagem já devolveu nesta volta, do mais novo ao
  /// mais antigo; `null` se ela ainda não foi pedida.
  static List<Map<Object?, Object?>>? _listed(DemoTurn turn) {
    final listed = turn.results[AssistantToolCatalog.listEntries];
    if (listed == null) return null;
    return [
      for (final entry in listed['lancamentos'] as List? ?? const [])
        if (entry is Map) entry,
    ];
  }

  static String? _latest(List<Map<Object?, Object?>>? listed) {
    final first = listed?.firstOrNull;
    return first == null ? null : '${first['id']}';
  }

  static DemoSlots _slots(DemoTurn turn, DemoIntent intent) =>
      DemoSlots.read(turn.question, intent, turn.catalog, turn.today);
}
