import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/demo_turn.dart';

/// Os pedidos que mexem num lançamento que já existe: corrigir, cancelar e
/// trocar a categoria.
///
/// Todos precisam do id. É o do último gasto que a Juju lançou nesta
/// conversa; sem ele, ela lista o mês e pega o mais recente — o mesmo
/// caminho que a descrição da ferramenta ensina ao modelo.
final class DemoEdits {
  /// Cria as edições sobre o último lançamento [lastEntryId], se houver.
  const new(this.lastEntryId);

  /// O último gasto lançado pela Juju nesta conversa.
  final String? lastEntryId;

  static const _none = 'Não achei lançamento neste mês para mexer.';

  /// "era 15", "foi ontem", "foi no débito".
  ChatReply correct(DemoTurn turn) => _onTarget(
    turn,
    AssistantToolCatalog.correctEntry,
    (id) => {
      'id': id,
      'valor_centavos': ?DemoText.cents(turn.question),
      'data': ?_date(turn),
      'forma': ?turn.catalog.paymentIn(turn.question),
    },
    _corrected,
  );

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

  /// "cancela o último", "lancei duas vezes".
  ChatReply cancel(DemoTurn turn) => _onTarget(
    turn,
    AssistantToolCatalog.cancelEntry,
    (id) => {'id': id},
    (done) => done['recebimento_desfeito_centavos'] != null
        ? 'Desfiz a entrada de '
              '${DemoText.money(done['recebimento_desfeito_centavos'])}.'
        : 'Cancelei ${done['descricao']}. Ele sai das contas do mês.',
  );

  /// "muda para farmácia", "era lanche".
  ChatReply recategorize(DemoTurn turn) {
    final category = turn.catalog.categoryIn(turn.question);
    if (category == null) {
      return turn.say('Para qual categoria? Ex.: "muda para farmácia".');
    }
    return _onTarget(
      turn,
      AssistantToolCatalog.recategorize,
      (id) => {'id': id, 'categoria_id': category.id},
      (done) => '${done['descricao']} agora está em ${done['categoria']}.',
    );
  }

  /// Pede [tool] sobre o lançamento certo e, com o resultado, responde com
  /// [said]. A recusa da ferramenta vai para a pessoa como veio.
  ChatReply _onTarget(
    DemoTurn turn,
    String tool,
    Map<String, Object?> Function(String id) arguments,
    String Function(Map<String, Object?> done) said,
  ) {
    final done = turn.results[tool];
    if (done != null) {
      final refused = done['erro'];
      return turn.say(refused == null ? said(done) : 'Não deu: $refused.');
    }
    final id = lastEntryId ?? _latestListed(turn);
    if (id != null) return turn.call(tool, arguments(id));
    if (turn.results.containsKey(AssistantToolCatalog.listEntries)) {
      return turn.say(_none);
    }
    return turn.call(AssistantToolCatalog.listEntries, const {});
  }

  /// O lançamento mais recente da listagem, que vem do mais novo ao mais
  /// antigo.
  static String? _latestListed(DemoTurn turn) {
    final listed = turn.results[AssistantToolCatalog.listEntries];
    final entries = listed?['lancamentos'];
    if (entries is! List || entries.isEmpty) return null;
    final first = entries.first;
    return first is Map ? '${first['id']}' : null;
  }

  static String? _date(DemoTurn turn) {
    final date = DemoText.date(turn.question, turn.today);
    return date == null ? null : DemoText.iso(date);
  }
}
