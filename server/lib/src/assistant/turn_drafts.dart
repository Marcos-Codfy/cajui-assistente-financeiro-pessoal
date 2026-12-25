import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/proposal/proposal.dart';

/// O que uma pergunta vai juntando enquanto as ferramentas respondem.
final class TurnDrafts {
  /// O que foi gravado, para o histórico da conversa.
  final written = <ChatMessage>[];

  /// O que espera o sim da pessoa.
  final proposals = <Proposal>[];

  /// O que o app vai desenhar.
  final pieces = <AnswerPiece>[];
}
