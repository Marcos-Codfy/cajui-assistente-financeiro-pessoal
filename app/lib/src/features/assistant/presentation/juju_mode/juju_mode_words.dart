import 'package:api_contract/api_contract.dart';

/// O nome de cada modo da Juju e o que ele muda na conversa.
extension JujuModeWords on JujuMode {
  /// O nome do modo.
  String get label => switch (this) {
    JujuMode.standard => 'Padrão',
    JujuMode.flash => 'Juju Flash',
    JujuMode.pro => 'Juju Pro',
    JujuMode.smart => 'Inteligente',
  };

  /// O que a pessoa ganha e o que perde com ele.
  String get about => switch (this) {
    JujuMode.standard =>
      'Pro na conversa escrita e Flash na conversa por voz. É como o app já '
          'vem.',
    JujuMode.flash =>
      'Responde mais rápido. Bom para lançar gastos, pagar contas e perguntas '
          'diretas. As análises saem mais simples.',
    JujuMode.pro =>
      'Pensa melhor: análises, comparações e planos mais completos. Demora '
          'mais para responder, o que se nota na voz, e gasta mais crédito da '
          'IA.',
    JujuMode.smart =>
      'A escolha é feita a cada pergunta: Flash no que é simples, Pro no que '
          'pede análise. Se no meio a Juju perceber que precisa pensar mais, '
          'ela troca sozinha.',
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
