import 'package:server/src/ai/chat_message.dart';

/// Uma troca da conversa: a pergunta, o que foi gravado por causa dela e a
/// resposta.
///
/// O gravado leva os pedidos de ferramenta e os resultados. Sem eles, o
/// modelo lia no histórico só "Lancei R$ 45,00", concluía que bastava dizer,
/// e parava de gravar a partir da segunda fala (23/12/2026).
typedef TalkTurn = ({
  String question,
  List<ChatMessage> written,
  String answer,
});
