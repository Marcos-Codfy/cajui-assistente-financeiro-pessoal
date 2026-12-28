import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';

/// O nome de cada modelo da Juju e o que ele muda na conversa.
extension JujuModeWords on JujuMode {
  /// O nome do modo.
  String get label => switch (this) {
    JujuMode.flash => 'Juju Flash',
    JujuMode.pro => 'Juju Pro',
    JujuMode.smart => 'Inteligente',
  };

  /// O que a pessoa ganha e o que perde com ele.
  String get about => switch (this) {
    JujuMode.flash =>
      'Responde mais rápido. Bom para lançar gastos, pagar contas e perguntas '
          'diretas. As análises saem mais simples.',
    JujuMode.pro =>
      'Pensa melhor: análises, comparações e planos mais completos. Demora '
          'mais para responder, o que se nota na voz, e gasta mais crédito da '
          'IA.',
    JujuMode.smart =>
      'A escolha é feita a cada pergunta: Flash no que é simples, Pro em '
          'análise e configuração. Se no meio a Juju perceber que precisa '
          'pensar mais, ela troca sozinha.',
  };
}

/// Como a escolha se apresenta em cada conversa.
extension JujuChannelWords on JujuChannel {
  /// O título da escolha.
  String get title => switch (this) {
    JujuChannel.chat => 'Modelo do chat',
    JujuChannel.voice => 'Modelo da conversa por voz',
  };

  /// O que vale saber antes de trocar.
  String get hint => switch (this) {
    JujuChannel.chat =>
      'A conversa por voz tem a escolha dela. Também dá para pedir: "usa o '
          'modo Pro".',
    JujuChannel.voice =>
      'O chat tem a escolha dele. Também dá para pedir: "usa o modo Flash".',
  };
}

/// O nome do modelo que respondeu.
extension JujuEngineWords on JujuEngine {
  /// A linha embaixo da resposta, no Inteligente (RN-1211).
  String get answeredBy => switch (this) {
    JujuEngine.flash => 'Respondido no Juju Flash',
    JujuEngine.pro => 'Respondido no Juju Pro',
  };
}
