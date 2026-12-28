import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';

/// Um assistente que responde o que o teste combinou, na ordem dada, e só
/// quando o teste manda — para dar tempo de ver a tela esperando.
class ScriptedAssistant implements AssistantGateway {
  /// Cria o assistente com as respostas [replies]. As frases de [pieces]
  /// saem aos pedaços, antes da resposta, a quem pediu (BL-138).
  new(this.replies, {this.pieces = const [], this.resetAfter});

  /// As frases que saem aos pedaços em cada pergunta que as pede.
  final List<String> pieces;

  /// Depois de quantas frases vem o aviso de recomeço: as de antes eram da
  /// rodada em que a IA foi consultar os lançamentos.
  final int? resetAfter;

  /// As respostas, na ordem em que saem; a última se repete.
  List<AssistantReply> replies;

  /// As perguntas recebidas.
  final List<String> asked = [];

  /// Os números do mês que vieram com cada pergunta.
  final List<MonthFigures?> months = [];

  /// Se cada pergunta veio da conversa por voz.
  final List<bool> voices = [];

  /// O modo da Juju que veio com cada pergunta.
  final List<JujuMode> modes = [];

  /// O identificador que veio com cada pergunta.
  final List<String?> requestIds = [];

  /// A proposta que cada pergunta respondeu.
  final proposalIds = <String?>[];

  /// O que foi preenchido em cada toque numa ficha, e o que volta deles.
  final fills = <(String, Map<String, Object>)>[];

  /// As fichas refeitas, na ordem dos toques; a última se repete.
  List<AssistantReply> filled = const [];

  /// As perguntas que o app mandou parar.
  final List<String> stopped = [];

  /// Quantos pedidos foram interrompidos na conexão.
  int cancels = 0;

  /// O que a pergunta parada já tinha gravado.
  List<AssistantActionDone> doneBeforeStop = const [];

  Completer<void>? _gate;

  /// Faz a próxima resposta esperar até [release] ser chamado. Devolve quem
  /// solta só ela, para o teste que tem duas perguntas no ar.
  void Function() hold() => (_gate = Completer<void>()).complete;

  /// Solta a resposta que estava esperando.
  void release() => _gate?.complete();

  @override
  Future<AssistantReply> ask(
    String message, {
    MonthFigures? month,
    bool voice = false,
    void Function(String piece)? onPiece,
    void Function()? onReset,
    String? requestId,
    String? proposalId,
    Future<void>? cancel,
    JujuMode mode = JujuMode.standard,
  }) async {
    final turn = asked.length;
    modes.add(mode);
    asked.add(message);
    requestIds.add(requestId);
    proposalIds.add(proposalId);
    unawaited(cancel?.then((_) => cancels++));
    months.add(month);
    voices.add(voice);
    if (onPiece != null) {
      for (final (i, piece) in pieces.indexed) {
        if (i == resetAfter) onReset?.call();
        onPiece(piece);
      }
    }
    final gate = _gate;
    await gate?.future;
    if (identical(gate, _gate)) _gate = null;
    return replies[turn < replies.length ? turn : replies.length - 1];
  }

  @override
  Future<AssistantReply> fill(
    String proposalId,
    Map<String, Object> values,
  ) async {
    fills.add((proposalId, values));
    return filled[fills.length <= filled.length
        ? fills.length - 1
        : filled.length - 1];
  }

  @override
  Future<List<AssistantActionDone>> stop(String requestId) async {
    stopped.add(requestId);
    return doneBeforeStop;
  }
}
