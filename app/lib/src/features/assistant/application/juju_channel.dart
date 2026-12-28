import 'package:api_contract/api_contract.dart';

/// As duas conversas com a Juju, cada uma com o seu modelo (RN-1209): quem
/// lê espera um pouco mais por uma resposta melhor, e quem ouve quer a
/// resposta já.
enum JujuChannel {
  /// A conversa escrita, inclusive com o ditado do campo.
  chat(JujuMode.pro),

  /// A conversa por voz, em tela cheia.
  voice(JujuMode.flash);

  new(this.standard);

  /// O modelo de fábrica, de quem nunca escolheu.
  final JujuMode standard;
}
