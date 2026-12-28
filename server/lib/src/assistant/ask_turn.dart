import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_context.dart';
import 'package:server/src/assistant/assistant_tools.dart';
import 'package:server/src/assistant/engine/engine_choice.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/turn_drafts.dart';

/// O que acompanha uma pergunta pelo laço inteiro: o mês, as ferramentas,
/// os valores que a resposta pode citar, a porta das frases (aos pedaços), o
/// pedido de parar, as medidas, qual modelo responde, o que foi gravado, para
/// o histórico, o que espera o sim da pessoa e o que o app vai desenhar.
typedef AskTurn = ({
  AssistantContext context,
  AssistantTools tools,
  Set<int> known,
  SpokenGate? gate,
  EngineChoice engine,
  AskCancellation cancellation,
  AskTrace trace,
  TurnDrafts drafts,
});

/// O que uma ferramenta trouxe entra na pergunta.
extension AskTurnNotes on AskTurn {
  /// Anota aqui e em [actions] o que [outcome], a resposta ao pedido [call],
  /// trouxe.
  void note(ToolCall call, ToolOutcome outcome, List<AssistantAction> actions) {
    if (outcome.piece case final piece?) drafts.pieces.add(piece);
    if (outcome.proposal case final proposal?) drafts.proposals.add(proposal);
    if (outcome.action case final action?) {
      actions.add(action);
      gate?.recordWrite();
      drafts.written.addAll(_exchange(call, outcome));
    }
    known
      ..addAll(AmountCheck.intsIn(call.arguments))
      ..addAll(AmountCheck.intsIn(outcome.result));
  }

  /// O pedido [call] e o resultado dele, como ficam no histórico.
  static List<ChatMessage> _exchange(ToolCall call, ToolOutcome outcome) => [
    ChatMessage.assistant('', toolCalls: [call]),
    ChatMessage.tool(outcome.json, toolCallId: call.id),
  ];
}
