import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Por onde o app conversa com o assistente.
///
/// O app manda a pergunta e os números do mês que ele mostra na tela. O resto
/// do contexto é montado no servidor (RN-915), a chave da IA existe só lá
/// (RN-907), e é lá que o assistente lança e cancela quando a pessoa pede
/// (ADR-021). Os números vão junto porque o servidor só conhece o que já
/// sincronizou, e a Juju dizia um saldo diferente da tela (15/10/2026).
abstract interface class AssistantGateway {
  /// Pergunta [message] e espera a resposta inteira. [month] são os números
  /// do mês como a tela mostra; nulo enquanto o registro não abriu. Com
  /// [voice], a pergunta veio da conversa por voz, e a resposta vem curta,
  /// para ser ouvida (BL-139). Com [onPiece], cada frase já conferida pelo
  /// servidor chega enquanto a IA escreve, para a voz começar antes
  /// (BL-138); a resposta inteira continua sendo o que esta função devolve.
  /// [onReset] avisa que as frases já chegadas eram de uma rodada em que a
  /// IA foi consultar os lançamentos, e não o começo da resposta.
  ///
  /// [requestId] identifica a pergunta: repetir com o mesmo devolve o mesmo
  /// resultado, sem lançar de novo. Quando [cancel] completa, o pedido é
  /// interrompido de verdade, e não só esquecido pela tela.
  ///
  /// [proposalId] vai com o sim ou o não de um botão: a resposta vale só
  /// para aquela proposta (RN-1170). [mode] diz como a Juju deve pensar
  /// (RN-1209).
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
  });

  /// Preenche os campos [values] da ficha [proposalId] (RN-1202). Não passa
  /// pela IA nem grava: volta a mesma proposta, refeita.
  Future<AssistantReply> fill(String proposalId, Map<String, Object> values);

  /// Manda o servidor parar a pergunta [requestId] e devolve o que ela já
  /// tinha gravado. Sem rede, ou com um servidor que ainda não sabe parar,
  /// a lista volta vazia.
  Future<List<AssistantActionDone>> stop(String requestId);
}

/// O caminho até o assistente. A raiz do app decide qual.
final assistantGatewayProvider = Provider<AssistantGateway>(
  (ref) => throw StateError('assistantGatewayProvider sem override na raiz.'),
);
