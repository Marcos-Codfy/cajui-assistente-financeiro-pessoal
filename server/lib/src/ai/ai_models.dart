import 'package:meta/meta.dart';

/// Que modelo da DeepSeek atende cada uso, num lugar só.
///
/// Conferido na página oficial em 23/12/2026: `deepseek-flash` aceita imagem
/// e `deepseek-v4-pro` não; `deepseek-v4-flash` é nome antigo do primeiro.
/// Antes, a foto ia para o `pro`, era recusada, e o servidor lia só o texto
/// sem ninguém ficar sabendo.
@immutable
final class AiModels {
  /// Cria a escolha; o que não vier fica no padrão.
  const new({
    this.chat = pro,
    this.spoken = flash,
    this.image = flash,
    this.extract = flash,
  });

  /// A escolha com as trocas de [environment]: um modelo novo entra pela
  /// configuração do serviço, sem recompilar.
  factory fromEnvironment(Map<String, String> environment) {
    String pick(String name, String standard) {
      final value = environment[name]?.trim() ?? '';
      return value.isEmpty ? standard : value;
    }

    return AiModels(
      chat: pick('AI_MODEL_CHAT', pro),
      spoken: pick('AI_MODEL_SPOKEN', flash),
      image: pick('AI_MODEL_IMAGE', flash),
      extract: pick('AI_MODEL_EXTRACT', flash),
    );
  }

  /// O modelo rápido, o único que lê imagem.
  static const flash = 'deepseek-flash';

  /// O modelo mais forte, só de texto.
  static const pro = 'deepseek-v4-pro';

  /// A conversa escrita: é onde um número errado vira lançamento errado.
  final String chat;

  /// A resposta falada, em que o tempo até a primeira frase é o que a
  /// pessoa sente.
  final String spoken;

  /// Qualquer pedido que leva imagem: a foto do comprovante e a página do
  /// extrato.
  final String image;

  /// A leitura de comprovante e de extrato só pelo texto, em JSON.
  final String extract;

  /// O modelo de uma conversa: com imagem, só o que enxerga serve; falada,
  /// o rápido; o resto, o mais forte.
  String forTalk({required bool hasImages, bool quick = false}) {
    if (hasImages) return image;
    return quick ? spoken : chat;
  }
}
