import 'dart:async';

import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/memory/talk_store.dart';
import 'package:server/src/assistant/talk_turn.dart';

/// A **janela** da conversa (RN-959): só as trocas mais recentes acompanham
/// cada pergunta. O que saiu da janela não é enviado nem resumido, e some
/// também do disco.
///
/// Vive na memória do processo, por sessão. Com um [TalkStore], a mesma
/// janela é guardada cifrada, e um reinício do servidor não faz a Juju
/// esquecer o que acabou de ouvir (RN-1176). Cada troca vence em [keepFor].
final class ConversationWindow {
  /// Cria a janela vazia, com lugar para [size] trocas por sessão. [now] vem
  /// de fora para o teste andar no tempo.
  new({
    this.size = 8,
    this.maxSessions = 50,
    this.keepFor = const Duration(hours: 24),
    this._store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Cria a janela com o que [store] guardou da última vez.
  static Future<ConversationWindow> restored(
    TalkStore store, {
    DateTime Function()? now,
  }) async {
    final window = ConversationWindow(store: store, now: now);
    final saved = await store.load();
    for (final MapEntry(key: id, value: turns) in saved.entries) {
      final fresh = window._fresh(turns);
      final extra = fresh.length - window.size;
      if (fresh.isEmpty) continue;
      window._bySession[id] = extra > 0 ? fresh.sublist(extra) : fresh;
    }
    window._evict();
    return window;
  }

  /// Quantas trocas ficam por sessão.
  final int size;

  /// Quantas sessões têm janela ao mesmo tempo. Usuário único tem poucas; o
  /// teto existe para a memória não crescer sem limite.
  final int maxSessions;

  /// Por quanto tempo uma troca vale.
  final Duration keepFor;

  final TalkStore? _store;
  final DateTime Function() _now;
  final Map<String, List<TalkTurn>> _bySession = {};

  /// As trocas recentes da sessão [sessionId], da mais antiga para a mais
  /// nova.
  List<TalkTurn> of(String sessionId) =>
      List.unmodifiable(_fresh(_bySession[sessionId] ?? const []));

  /// Os valores das falas anteriores de [sessionId]: os que a pessoa digitou e
  /// os que foram gravados. "Você lançou a farmácia?" se responde com o valor
  /// dela. Os das respostas ficam de fora: um saldo de antes já pode ter
  /// mudado.
  Set<int> amountsIn(String sessionId) => {
    for (final turn in of(sessionId)) ...[
      ...AmountCheck.typedIn(turn.question),
      for (final message in turn.written)
        for (final call in message.toolCalls)
          ...AmountCheck.intsIn(call.arguments),
      for (final action in turn.actions) action.amountCents,
    ],
  };

  /// Acrescenta a troca à sessão [sessionId]. [written] é o que foi gravado
  /// por causa da pergunta, como a IA o lê, e [actions], como o app o mostra.
  void add(
    String sessionId,
    String question,
    String answer, {
    List<ChatMessage> written = const [],
    List<AssistantAction> actions = const [],
  }) {
    final turn = (
      question: question,
      written: written,
      answer: answer,
      actions: actions,
      at: _now(),
    );
    final talk = [..._fresh(_bySession.remove(sessionId) ?? const []), turn];
    if (talk.length > size) talk.removeAt(0);
    _bySession[sessionId] = talk;
    _evict();
    _save();
  }

  /// Esquece a conversa da sessão [sessionId], na memória e no disco.
  void forget(String sessionId) {
    _bySession.remove(sessionId);
    _save();
  }

  void _evict() {
    while (_bySession.length > maxSessions) {
      _bySession.remove(_bySession.keys.first);
    }
  }

  /// Guarda sem esperar: a resposta não atrasa por causa do disco, e a falha
  /// ao guardar não derruba a conversa.
  void _save() {
    final store = _store;
    if (store == null) return;
    _bySession.removeWhere((_, turns) => _fresh(turns).isEmpty);
    unawaited(
      store.save({
        for (final MapEntry(key: id, value: turns) in _bySession.entries)
          id: _fresh(turns),
      }),
    );
  }

  List<TalkTurn> _fresh(List<TalkTurn> turns) => [
    for (final turn in turns)
      if (_now().difference(turn.at) < keepFor) turn,
  ];
}
