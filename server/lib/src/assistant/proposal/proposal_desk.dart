import 'dart:convert';

import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/confirmation_reader.dart';
import 'package:server/src/assistant/proposal/confirmation_reply.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/assistant/write_receipt.dart';

/// A resposta dada sem a IA, e o que foi gravado, para o histórico.
typedef Settled = ({AssistantAnswer answer, List<ChatMessage> written});

/// As propostas abertas, uma por conversa (RN-1170).
///
/// Vive na memória do processo e vence em [keepFor]: um sim dito meia hora
/// depois já não é resposta àquela pergunta.
final class ProposalDesk {
  /// Cria a mesa. [now] vem de fora para o teste andar no tempo.
  new({this.keepFor = const Duration(minutes: 10), DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Por quanto tempo uma proposta espera o sim.
  final Duration keepFor;

  final DateTime Function() _now;
  final Map<String, _Slot> _open = {};
  final Map<String, _Done> _done = {};

  static const _again = AssistantAnswer(
    text: 'Isso já foi feito. Não gravei de novo.',
  );
  static const _expired = AssistantAnswer(
    text:
        'Essa proposta passou de dez minutos e venceu. Nada foi gravado. Peça '
        'de novo e eu monto outra.',
  );
  static const _stale = AssistantAnswer(
    text: 'Essa proposta já não vale, e nada foi gravado agora.',
  );
  static const _discarded = AssistantAnswer(
    text: 'Tudo bem. Nada foi gravado.',
  );

  /// A proposta da conversa [session] que espera o sim, como acompanha a
  /// pergunta, para a IA corrigir se a pessoa mudar um detalhe (RN-1171). Sem
  /// [session], a de só consulta, nunca há proposta.
  Map<String, Object?> contextOf(String? session) => {
    if (session != null) 'proposta_aberta': ?openOf(session)?.toContext(),
  };

  /// A proposta que a sessão [sessionId] ainda pode confirmar.
  Proposal? openOf(String sessionId) {
    final slot = _open[sessionId];
    return slot == null || _isOld(slot.at) ? null : slot.proposal;
  }

  /// Abre [proposal] na sessão [sessionId], no lugar da que estivesse lá.
  void open(String sessionId, Proposal proposal) {
    _open.removeWhere((_, slot) => _isOld(slot.at));
    _done
      ..removeWhere((_, done) => _isOld(done.at))
      ..remove(sessionId);
    _open[sessionId] = (proposal: proposal, at: _now(), isAsked: true);
  }

  /// A Juju respondeu [text] sem proposta nova. Se terminou em outra
  /// pergunta, o próximo sim é para essa pergunta, e não para a proposta.
  void answered(String sessionId, String text) {
    final slot = _open[sessionId];
    if (slot == null || !text.trimRight().endsWith('?')) return;
    _open[sessionId] = (proposal: slot.proposal, at: slot.at, isAsked: false);
  }

  /// Resolve [message] sem a IA, quando ela é só um sim ou um não; `null`
  /// quando a frase é outra coisa. [proposalId] vem do botão do app, e diz
  /// exatamente a que proposta a pessoa respondeu.
  Future<Settled?> settle(
    String sessionId,
    String message, {
    String? proposalId,
  }) async {
    final slot = _open[sessionId];
    if (slot == null) return await _late(sessionId, message, proposalId);
    final reply = ConfirmationReader.read(message, slot.proposal.kind);
    if (reply == ConfirmationReply.other) return null;
    if (proposalId != null && proposalId != slot.proposal.id) {
      return _said(_stale);
    }
    if (proposalId == null && !slot.isAsked) return null;
    // Sai da mesa antes de gravar: o segundo sim, mesmo simultâneo, já não a
    // encontra (RN-1172).
    _open.remove(sessionId);
    if (_isOld(slot.at)) return _said(_expired);
    if (reply == ConfirmationReply.no) return _said(_discarded);
    final work = _commit(sessionId, slot);
    _done[sessionId] = (work: work, kind: slot.proposal.kind, at: _now());
    return await work;
  }

  /// Sem proposta aberta: o sim repetido, o botão de um cartão antigo ou uma
  /// frase qualquer.
  Future<Settled?> _late(
    String sessionId,
    String message,
    String? proposalId,
  ) async {
    final done = _done[sessionId];
    final kind = done?.kind ?? ProposalKind.save;
    final reply = ConfirmationReader.read(message, kind);
    final isRepeat = done != null && !_isOld(done.at);
    if (reply != ConfirmationReply.yes || !isRepeat) {
      _done.remove(sessionId);
      final isAnswer = reply != ConfirmationReply.other;
      return proposalId != null && isAnswer ? _said(_stale) : null;
    }
    final first = await done.work;
    // Quando o primeiro não gravou, o segundo repete o motivo.
    return _said(first.answer.actions.isEmpty ? first.answer : _again);
  }

  Future<Settled> _commit(String sessionId, _Slot slot) async {
    final proposal = slot.proposal;
    try {
      final action = await proposal.commit();
      return (
        answer: AssistantAnswer(
          text: WriteReceipt.of(action),
          actions: [action],
        ),
        written: _exchange(proposal, action.id, action.label),
      );
    } on ToolRefusal {
      return _said(_changed);
    } on Object {
      // Falha do disco, por exemplo: a proposta volta, e o sim pode ser dito
      // de novo.
      _open.putIfAbsent(sessionId, () => slot);
      _done.remove(sessionId);
      rethrow;
    }
  }

  static const _changed = AssistantAnswer(
    text:
        'O cadastro mudou desde que eu perguntei, e nada foi gravado. Peça de '
        'novo.',
  );

  /// O pedido e o resultado, como ficam no histórico: é daí que a IA tira o
  /// id quando a pessoa diz "desfaz" logo depois.
  static List<ChatMessage> _exchange(
    Proposal proposal,
    String id,
    String label,
  ) {
    final call = proposal.request;
    if (call == null) return const [];
    return [
      ChatMessage.assistant('', toolCalls: [call]),
      ChatMessage.tool(
        jsonEncode({'ok': true, 'id': id, 'o_que': label}),
        toolCallId: call.id,
      ),
    ];
  }

  static Settled _said(AssistantAnswer answer) =>
      (answer: answer, written: const []);

  bool _isOld(DateTime at) => _now().difference(at) >= keepFor;
}

/// Uma proposta aberta. Sem `isAsked`, a última pergunta da Juju foi outra.
typedef _Slot = ({Proposal proposal, DateTime at, bool isAsked});

/// O último sim da conversa, para o repetido não gravar outra vez.
typedef _Done = ({Future<Settled> work, ProposalKind kind, DateTime at});
