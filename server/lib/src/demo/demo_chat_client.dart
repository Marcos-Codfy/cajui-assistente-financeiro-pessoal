import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/statement_prompt.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/demo/demo_answers.dart';
import 'package:server/src/demo/demo_app.dart';
import 'package:server/src/demo/demo_edits.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_statement.dart';
import 'package:server/src/demo/demo_turn.dart';
import 'package:server/src/demo/demo_writes.dart';
import 'package:server/src/demo/nlp/ensemble_intent_classifier.dart';
import 'package:server/src/demo/nlp/help_retriever.dart';
import 'package:server/src/demo/nlp/intent_classifier.dart';
import 'package:server/src/demo/registry/demo_registry.dart';

/// A Juju da demonstração: responde no lugar do modelo de linguagem, sem
/// rede e sem chave.
///
/// Entra pela mesma porta (`ChatClient`) que a DeepSeek e o Claude, então
/// tudo o que vem depois é o servidor de verdade: as ferramentas gravam no
/// registro com as regras de sempre, o orçamento conta, e a resposta passa
/// pela conferência de valores. Só a leitura da frase é local: um
/// classificador de NLP clássico (TF-IDF, Naive Bayes e regras), sem modelo.
final class DemoChatClient extends ChatClient {
  /// Cria a Juju de demonstração, que lê o pedido com [classifier] e
  /// responde pergunta de conceito com [help]. Sem eles, aprende com as
  /// frases de treino ao ser criada.
  new({IntentClassifier? classifier, HelpRetriever? help})
    : _classifier = classifier ?? EnsembleIntentClassifier.trained(),
      _help = help ?? HelpRetriever.of();

  final IntentClassifier _classifier;
  final HelpRetriever _help;

  /// O último gasto lançado, para "era 15" e "cancela" saberem qual é.
  String? _lastEntry;

  /// O começo do pedido de nova tentativa que o servidor manda quando a
  /// resposta cita um valor sem origem (RN-943).
  static const _retry = 'Estes valores da sua resposta';

  /// Fora da conversa, só o extrato tem leitura de demonstração. O resto
  /// (a classificação de comprovante) cai nas regras locais, como num
  /// servidor sem chave.
  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) async {
    if (system != StatementPrompt.system) throw const ChatUnavailable();
    return ChatReply(
      content: DemoStatement.answer(user),
      promptTokens: 0,
      completionTokens: 0,
    );
  }

  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) async {
    // O extrato com a imagem da página chega por aqui; a demonstração lê
    // só o texto, que vem junto.
    if (json) {
      return await complete(
        system: messages.first.content,
        user: messages.last.content,
        maxTokens: maxTokens,
      );
    }
    final turn = DemoTurn.of(messages, draws: DemoApp.isOffered(tools));
    _remember(turn);
    if (turn.question.startsWith(_retry)) {
      return turn.say('Pronto. Confira o resultado em Lançamentos.');
    }
    if (turn.draws) {
      if (DemoApp.answer(turn) case final reply?) return reply;
    }
    final guess = _classifier.classify(turn.question, turn.catalog);
    final amended = _amends(turn, guess.intent)
        ? DemoRegistry.amend(turn)
        : null;
    return amended ?? _answer(turn, guess.intent);
  }

  /// Com uma proposta aberta, "não, vence dia 12" muda a proposta. Gasto,
  /// pergunta e cadastro novo continuam sendo o que são.
  static bool _amends(DemoTurn turn, DemoIntent intent) =>
      turn.catalog.openProposal != null &&
      (_amending.contains(intent) ||
          RegExp(
            r'^\s*(?:n[ãa]o|sim|mas|na verdade)\b',
            caseSensitive: false,
          ).hasMatch(turn.question));

  static const Set<DemoIntent> _amending = {
    DemoIntent.correct,
    DemoIntent.correctItem,
    DemoIntent.unknown,
  };

  void _remember(DemoTurn turn) {
    final recorded = turn.results[AssistantToolCatalog.recordExpense];
    final id = recorded?['id'];
    if (id is String) _lastEntry = id;
    final cancelled = turn.results[AssistantToolCatalog.cancelEntry];
    if (cancelled != null && cancelled['id'] == _lastEntry) _lastEntry = null;
  }

  ChatReply _answer(DemoTurn turn, DemoIntent intent) {
    final edits = DemoEdits(_lastEntry);
    return switch (intent) {
      DemoIntent.expense => DemoWrites.expense(turn),
      DemoIntent.payBill => DemoWrites.payBill(turn),
      DemoIntent.income => DemoWrites.income(turn),
      DemoIntent.debt => DemoWrites.debt(turn),
      DemoIntent.correct => edits.correct(turn),
      DemoIntent.cancel => edits.cancel(turn),
      DemoIntent.recategorize => edits.recategorize(turn),
      DemoIntent.list => DemoAnswers.list(turn),
      DemoIntent.dueBills => DemoAnswers.dueBills(turn),
      DemoIntent.numbers => DemoAnswers.numbers(turn),
      DemoIntent.help => DemoAnswers.help(turn),
      DemoIntent.concept => DemoAnswers.concept(
        turn,
        _help.answer(turn.question),
      ),
      DemoIntent.registerItem => DemoRegistry.register(turn),
      DemoIntent.correctItem => DemoRegistry.correct(turn),
      DemoIntent.removeItem => DemoRegistry.remove(turn),
      DemoIntent.restoreItem => DemoRegistry.restore(turn),
      DemoIntent.unknown => DemoAnswers.unknown(turn),
    };
  }
}
