import 'package:cajui/src/features/assistant/application/juju_persona.dart';

/// O nome e a frase de cada voz da Juju, como aparecem em Ajustes (BL-144).
extension JujuPersonaWords on JujuPersona {
  /// O nome da voz.
  String get label => switch (this) {
    JujuPersona.dora => 'Dora',
    JujuPersona.cla => 'Cla',
  };

  /// De onde vem a voz, numa frase.
  String get about => switch (this) {
    JujuPersona.cla =>
      'A voz padrão, treinada com a voz da Cla, que autorizou o uso. '
          'Baixa do seu servidor',
    JujuPersona.dora => 'A outra opção, que baixa sem precisar do servidor',
  };
}
