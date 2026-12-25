import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/batch_commit.dart';
import 'package:server/src/assistant/proposal/confirmation_reader.dart';
import 'package:server/src/assistant/proposal/confirmation_reply.dart';
import 'package:server/src/assistant/proposal/field_reader.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// A resposta dada sem a IA, e o que foi gravado, para o histórico.
typedef Settled = ({AssistantAnswer answer, List<ChatMessage> written});

/// As propostas abertas, um conjunto por conversa (RN-1170, RN-1204).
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
  final Map<String, List<_Done>> _done = {};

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
  static const _discarded = 'Tudo bem. Nada foi gravado.';

  /// As propostas da conversa [session] que esperam o sim, como acompanham a
  /// pergunta, para a IA corrigir se a pessoa mudar um detalhe (RN-1171). Sem
  /// [session], a de só consulta, nunca há proposta.
  Map<String, Object?> contextOf(String? session) => {
    if (session != null) ...?openOf(session)?.toContext(),
  };

  /// As propostas que a sessão [sessionId] ainda pode confirmar.
  ProposalBatch? openOf(String sessionId) {
    final slot = _open[sessionId];
    return slot == null || _isOld(slot.at) ? null : slot.batch;
  }

  /// Abre [batch] na sessão [sessionId] e devolve o que ficou aberto: quando
  /// ele corrige uma das que já esperavam, as outras continuam.
  ProposalBatch open(String sessionId, ProposalBatch batch) {
    final now = openOf(sessionId)?.absorbing(batch) ?? batch;
    _open.removeWhere((_, slot) => _isOld(slot.at));
    _done
      ..removeWhere((_, done) => done.every((each) => _isOld(each.at)))
      ..remove(sessionId);
    _open[sessionId] = (batch: now, at: _now(), isAsked: true);
    return now;
  }

  /// A Juju respondeu [text] sem proposta nova. Se terminou em outra
  /// pergunta, o próximo sim é para essa pergunta, e não para a proposta.
  void answered(String sessionId, String text) {
    final slot = _open[sessionId];
    if (slot == null || !text.trimRight().endsWith('?')) return;
    _open[sessionId] = (batch: slot.batch, at: slot.at, isAsked: false);
  }

  /// Resolve [message] sem a IA, quando ela é só um sim, um não ou o dado que
  /// faltava; `null` quando a frase é outra coisa. [proposalId] vem do toque
  /// no app, e diz exatamente a que proposta a pessoa respondeu.
  Future<Settled?> settle(
    String sessionId,
    String message, {
    String? proposalId,
  }) async {
    final slot = _open[sessionId];
    if (slot == null || _isDone(sessionId, proposalId)) {
      return await _late(sessionId, message, proposalId);
    }
    final asked = _targets(slot.batch, proposalId);
    final reply = _read(message, asked ?? slot.batch.proposals);
    if (reply == ConfirmationReply.other) {
      return proposalId == null
          ? _answeredField(sessionId, slot, message)
          : null;
    }
    if (asked == null) return _said(_stale);
    if (proposalId == null && !slot.isAsked) return null;
    if (_isOld(slot.at)) return _expire(sessionId);
    return reply == ConfirmationReply.no
        ? _discard(sessionId, slot, asked)
        : await _confirm(sessionId, slot, asked);
  }

  /// O toque num campo da ficha: põe [values] na proposta [proposalId] e a
  /// refaz, sem a IA (RN-1202). Nada é gravado.
  Settled fill(
    String sessionId,
    String proposalId,
    Map<String, Object?> values,
  ) {
    final slot = _open[sessionId];
    final proposal = slot?.batch.find(proposalId);
    if (slot == null || proposal == null) return _said(_stale);
    if (_isOld(slot.at)) return _expire(sessionId);
    return proposal.accepts(values)
        ? _refilled(sessionId, slot, proposal, values)
        : _said(_unfit(slot.batch));
  }

  static AssistantAnswer _unfit(ProposalBatch batch, [String? why]) =>
      AssistantAnswer(
        text: '${why ?? 'Esse valor não serve aqui.'} ${batch.question}',
        proposals: batch,
      );

  Settled _refilled(
    String sessionId,
    _Slot slot,
    Proposal proposal,
    Map<String, Object?> values,
  ) {
    try {
      final fresh = proposal.form!.refill(values).copyWith(id: proposal.id);
      final batch = slot.batch.replacing(proposal.id, fresh);
      _open[sessionId] = (batch: batch, at: _now(), isAsked: true);
      return _said(AssistantAnswer(text: batch.question, proposals: batch));
    } on ToolRefusal {
      return _said(
        _unfit(slot.batch, 'Esse valor não combina com o resto do cadastro.'),
      );
    }
  }

  /// "Dia 10", dito logo depois de ela perguntar o dia.
  Settled? _answeredField(String sessionId, _Slot slot, String message) {
    final gap = slot.batch.incomplete;
    if (gap == null || !slot.isAsked || _isOld(slot.at)) return null;
    final field = gap.missing.first;
    final value = FieldReader.read(message, field);
    return value == null
        ? null
        : _refilled(sessionId, slot, gap, {field.name: value});
  }

  /// As propostas a que [proposalId] se refere; todas, sem ele. `null` quando
  /// é de um cartão antigo.
  static List<Proposal>? _targets(ProposalBatch batch, String? proposalId) {
    if (proposalId == null || proposalId == batch.id) return batch.proposals;
    final one = batch.find(proposalId);
    return one == null ? null : [one];
  }

  /// O sim precisa servir a todas: "apaga" não confirma uma de guardar.
  static ConfirmationReply _read(String message, List<Proposal> proposals) {
    final replies = {
      for (final each in proposals) ConfirmationReader.read(message, each.kind),
    };
    return replies.length == 1 ? replies.single : ConfirmationReply.other;
  }

  Settled _expire(String sessionId) {
    _open.remove(sessionId);
    return _said(_expired);
  }

  Settled _discard(String sessionId, _Slot slot, List<Proposal> dropped) {
    final rest = slot.batch.without({for (final each in dropped) each.id});
    _put(sessionId, rest);
    return _said(
      rest == null
          ? const AssistantAnswer(text: _discarded)
          : AssistantAnswer(
              text: 'Tudo bem, tirei da lista. ${rest.question}',
              proposals: rest,
            ),
    );
  }

  Future<Settled> _confirm(
    String sessionId,
    _Slot slot,
    List<Proposal> agreed,
  ) async {
    final gap = agreed.where((each) => !each.isComplete).firstOrNull;
    if (gap != null) {
      return _said(
        _unfit(slot.batch, 'Ainda falta um dado, e nada foi gravado.'),
      );
    }
    // Saem da mesa antes de gravar: o segundo sim, mesmo simultâneo, já não
    // as encontra (RN-1172).
    final ids = {for (final each in agreed) each.id};
    final rest = slot.batch.without(ids);
    _put(sessionId, rest);
    final work = _commit(sessionId, slot, agreed, rest);
    _done.putIfAbsent(sessionId, () => []).add((
      ids: {...ids, if (rest == null) slot.batch.id},
      work: work,
      kind: agreed.first.kind,
      at: _now(),
    ));
    return await work;
  }

  void _put(String sessionId, ProposalBatch? batch) => batch == null
      ? _open.remove(sessionId)
      : _open[sessionId] = (batch: batch, at: _now(), isAsked: true);

  Future<Settled> _commit(
    String sessionId,
    _Slot slot,
    List<Proposal> agreed,
    ProposalBatch? rest,
  ) async {
    try {
      final (:answer, :written, :unsaved) = await BatchCommit.of(
        agreed,
        rest: rest,
      );
      if (unsaved.isNotEmpty) _put(sessionId, ProposalBatch(unsaved));
      return (answer: answer, written: written);
    } on Object {
      // Falha do disco, por exemplo: as propostas voltam, e o sim pode ser
      // dito de novo.
      _open[sessionId] = slot;
      _done.remove(sessionId);
      rethrow;
    }
  }

  bool _isDone(String sessionId, String? proposalId) =>
      proposalId != null &&
      (_done[sessionId] ?? const []).any(
        (done) => done.ids.contains(proposalId),
      );

  /// Sem proposta aberta, ou já confirmada: o sim repetido, o botão de um
  /// cartão antigo ou uma frase qualquer.
  Future<Settled?> _late(
    String sessionId,
    String message,
    String? proposalId,
  ) async {
    final all = _done[sessionId] ?? const [];
    final done = all
        .where((each) => proposalId == null || each.ids.contains(proposalId))
        .lastOrNull;
    final reply = ConfirmationReader.read(
      message,
      done?.kind ?? ProposalKind.save,
    );
    final isRepeat = done != null && !_isOld(done.at);
    if (reply != ConfirmationReply.yes || !isRepeat) {
      if (proposalId == null) _done.remove(sessionId);
      final isAnswer = reply != ConfirmationReply.other;
      return proposalId != null && isAnswer ? _said(_stale) : null;
    }
    final first = await done.work;
    // Quando o primeiro não gravou, o segundo repete o motivo.
    return _said(first.answer.actions.isEmpty ? first.answer : _again);
  }

  static Settled _said(AssistantAnswer answer) =>
      (answer: answer, written: const []);

  bool _isOld(DateTime at) => _now().difference(at) >= keepFor;
}

/// Um conjunto aberto. Sem `isAsked`, a última pergunta da Juju foi outra.
typedef _Slot = ({ProposalBatch batch, DateTime at, bool isAsked});

/// Um sim da conversa, para o repetido não gravar outra vez.
typedef _Done = ({
  Set<String> ids,
  Future<Settled> work,
  ProposalKind kind,
  DateTime at,
});
