import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_reply.dart';

import 'registry_house.dart';

/// A resposta de um modelo de verdade, que diz o nome dele.
ChatReply modelText(String content) => ChatReply(
  content: content,
  promptTokens: 900,
  completionTokens: 60,
  model: 'modelo',
);

/// Pergunta e devolve, para cada chamada à IA, se foi ao modelo rápido. A
/// chamada sem marca é a do mais capaz.
Future<(RegistryHouse, Map<String, Object?>, List<bool>)> askedIn(
  List<ChatReply> replies,
  String question, {
  JujuMode? mode,
  bool voice = false,
}) async {
  final house = await RegistryHouse.open(replies);
  final body = await house.say(question, draws: true, mode: mode, voice: voice);
  final quick = house.client.quickModes;
  final calls = house.client.conversations.length;
  // O rápido vem sempre antes: a troca não tem volta.
  return (house, body, [for (var i = 0; i < calls; i++) i < quick.length]);
}
