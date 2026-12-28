import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/setting_change.dart';
import 'package:meta/meta.dart';

/// O que voltou de uma pergunta ao assistente.
@immutable
sealed class AssistantReply {
  const new();
}

/// A resposta inteira, já conferida pelo servidor (RN-943).
final class AssistantAnswered extends AssistantReply {
  /// Cria a resposta [text], com o que foi feito em [actions].
  const new(
    this.text, {
    this.actions = const [],
    this.isFallback = false,
    this.proposals = const [],
    this.batchId,
    this.pieces = const [],
    this.changes = const [],
    this.busyId,
    this.problem,
    this.engine,
  });

  /// O texto. É mostrado como texto puro: nenhum endereço vira link (RN-948).
  final String text;

  /// O que o assistente fez no livro ao responder (ADR-021).
  final List<AssistantActionDone> actions;

  /// Se é a resposta de formato fixo, sem texto da IA.
  final bool isFallback;

  /// Os cadastros que esperam o sim da pessoa (RN-1204).
  final List<AssistantProposal> proposals;

  /// O identificador do conjunto, que vai com o "Guardar tudo".
  final String? batchId;

  /// O que o app desenha ou faz junto da resposta (RN-1200).
  final List<AnswerPiece> pieces;

  /// Os ajustes que esta resposta mudou, com o valor de antes (RN-1206).
  final List<SettingChange> changes;

  /// A proposta, ou o conjunto, com um toque a caminho do servidor.
  final String? busyId;

  /// Por que o último toque não chegou; a ficha continua como estava.
  final ErrorCode? problem;

  /// Qual modelo escreveu, quando quem escolheu foi o servidor (RN-1211).
  final JujuEngine? engine;

  /// A resposta depois de um toque na ficha: o texto e as propostas são os de
  /// [next], e o que já tinha sido feito continua com o próprio Desfazer.
  AssistantAnswered followedBy(AssistantAnswered next) => AssistantAnswered(
    next.text,
    actions: [...actions, ...next.actions],
    proposals: next.proposals,
    batchId: next.batchId,
    pieces: [...pieces, ...next.pieces],
    changes: changes,
    engine: engine,
  );

  /// A mesma resposta com um toque a caminho em [id].
  AssistantAnswered waiting(String id) => _with(busyId: id);

  /// A mesma resposta, com o toque que não chegou por causa de [code].
  AssistantAnswered failing(ErrorCode code) => _with(problem: code);

  /// A mesma resposta, com os ajustes já mudados.
  AssistantAnswered changing(List<SettingChange> done) => _with(changes: done);

  AssistantAnswered _with({
    String? busyId,
    ErrorCode? problem,
    List<SettingChange>? changes,
  }) => AssistantAnswered(
    text,
    actions: actions,
    isFallback: isFallback,
    proposals: proposals,
    batchId: batchId,
    pieces: pieces,
    changes: changes ?? this.changes,
    busyId: busyId,
    problem: problem,
    engine: engine,
  );
}

/// A pessoa parou a resposta no meio: fica o que já tinha aparecido, e o que
/// já tinha sido gravado, com o Desfazer. Parar não desfaz nada.
final class AssistantStopped extends AssistantReply {
  /// Cria a interrupção, com o texto [partial] que já estava na tela.
  const new({this.partial = '', this.actions = const []});

  /// As frases que já tinham chegado.
  final String partial;

  /// O que o assistente já tinha gravado quando parou.
  final List<AssistantActionDone> actions;
}

/// Não deu, pelo motivo [code] do catálogo: sem rede, IA fora do ar, pausa
/// pedida pelo provedor, teto de tokens.
final class AssistantFailed extends AssistantReply {
  /// Cria a falha de código [code].
  const new(this.code, {this.retryAfterSeconds});

  /// O código do catálogo.
  final ErrorCode code;

  /// Em quanto tempo dá para perguntar de novo, quando o erro traz contagem.
  final int? retryAfterSeconds;
}
