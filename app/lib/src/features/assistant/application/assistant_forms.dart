import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os toques numa ficha da conversa: preencher um dado, confirmar ou tirar
/// (RN-1202 e RN-1204). Nenhum deles passa pela IA.
class AssistantForms {
  /// Cria o caso de uso sobre os providers de [ref].
  new(this.ref);

  /// De onde saem o caminho até o servidor e os identificadores.
  final Ref ref;

  /// Os sins e nãos que saíram e ainda não voltaram. Repetir com o mesmo
  /// identificador devolve o mesmo resultado, sem gravar de novo: é o que
  /// deixa tocar outra vez em "Guardar" depois de cair a rede.
  final _unanswered = <String, String>{};

  /// Preenche [values] em [proposalId], uma das fichas de [reply].
  Future<AssistantAnswered> fill(
    AssistantAnswered reply,
    String proposalId,
    Map<String, Object> values,
  ) async => _merged(
    reply,
    await ref.read(assistantGatewayProvider).fill(proposalId, values),
  );

  /// Responde [answer], "Sim" ou "Não", a [proposalId]: uma ficha ou o
  /// conjunto inteiro.
  Future<AssistantAnswered> settle(
    AssistantAnswered reply,
    String proposalId,
    String answer,
  ) async {
    final key = '$proposalId $answer';
    final requestId = _unanswered[key] ??= ref.read(newIdProvider)();
    final next = await ref
        .read(assistantGatewayProvider)
        .ask(answer, requestId: requestId, proposalId: proposalId);
    if (next is AssistantAnswered) _unanswered.remove(key);
    return _merged(reply, next);
  }

  static AssistantAnswered _merged(
    AssistantAnswered before,
    AssistantReply next,
  ) => switch (next) {
    AssistantAnswered() => before.followedBy(next),
    AssistantFailed(:final code) => before.failing(code),
    AssistantStopped() => before,
  };
}

/// Os toques nas fichas da conversa.
final assistantFormsProvider = Provider<AssistantForms>(AssistantForms.new);
