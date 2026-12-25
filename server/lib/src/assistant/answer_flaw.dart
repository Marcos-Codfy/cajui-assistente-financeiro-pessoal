import 'package:meta/meta.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_prompt.dart';
import 'package:server/src/assistant/claim_check.dart';

/// O defeito de uma resposta: diz que gravou sem gravar, ou cita valores sem
/// origem. Sem nenhum dos dois, o texto é código de ferramenta.
@immutable
final class AnswerFlaw {
  const new _({required this.claimed, required this.unknown});

  /// O que impede a resposta [content] de sair; `null` quando nada impede.
  /// [known] são os valores que ela pode citar, e [wrote] diz se algo foi
  /// gravado nesta pergunta.
  static AnswerFlaw? of(String content, Set<int> known, {required bool wrote}) {
    final flaw = AnswerFlaw._(
      claimed: !wrote && ClaimCheck.isIn(content),
      // Conferido como a tela vai mostrar: sem a marcação, que escondia
      // "R$ **123,45**" da conferência.
      unknown: AmountCheck.unknownIn(AssistantAnswer.plain(content), known),
    );
    final clean = !flaw.claimed && flaw.unknown.isEmpty;
    return clean && !AssistantAnswer.isMarkup(content) ? null : flaw;
  }

  /// Se ela diz que gravou, e nada foi gravado (RN-1156).
  final bool claimed;

  /// Os valores sem origem (RN-943), em centavos.
  final List<int> unknown;

  /// O que se acrescenta para refazer a resposta [content]: a gravação que não
  /// houve ou os valores sem origem. O código de ferramenta no lugar do texto
  /// é um tropeço do modelo, e aí se repete a mesma pergunta, sem pôr o
  /// tropeço na conversa.
  List<ChatMessage> askAgain(String content) => [
    if (claimed || unknown.isNotEmpty) ...[
      ChatMessage.assistant(content),
      ChatMessage.user(
        claimed
            ? AssistantPrompt.claimCorrection
            : AssistantPrompt.amountCorrection(unknown),
      ),
    ],
  ];
}
