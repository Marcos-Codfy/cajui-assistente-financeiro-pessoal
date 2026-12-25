import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/assistant_action.dart';

/// Uma troca da conversa: a pergunta, o que foi gravado por causa dela, a
/// resposta e a hora, para a troca vencer (RN-1176).
///
/// O gravado leva os pedidos de ferramenta e os resultados. Sem eles, o
/// modelo lia no histórico só "Lancei R$ 45,00", concluía que bastava dizer,
/// e parava de gravar a partir da segunda fala (23/12/2026).
///
/// As ações dizem o id e o tipo do que foi gravado: é com elas que se confere,
/// na pergunta seguinte, o que a pessoa desfez depois (RN-1178).
typedef TalkTurn = ({
  String question,
  List<ChatMessage> written,
  String answer,
  List<AssistantAction> actions,
  DateTime at,
});
