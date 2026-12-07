import 'package:design_system/design_system.dart';

/// O nome e a frase de cada desenho do orbe, como aparecem em Ajustes.
extension VoiceOrbLookWords on CajuiVoiceOrbStyle {
  /// O nome do desenho.
  String get label => switch (this) {
    CajuiVoiceOrbStyle.ribbons => 'Fitas de luz',
    CajuiVoiceOrbStyle.glass => 'Esfera de vidro',
    CajuiVoiceOrbStyle.mist => 'Névoa de luz',
    CajuiVoiceOrbStyle.pollen => 'Globo de pólen',
    CajuiVoiceOrbStyle.everlasting => 'Sempre-viva',
  };

  /// O que se vê nele, numa frase.
  String get about => switch (this) {
    CajuiVoiceOrbStyle.ribbons =>
      'Fios de luz em volta de um círculo, que ondulam com a voz',
    CajuiVoiceOrbStyle.glass =>
      'Uma bola de vidro com luz líquida girando dentro',
    CajuiVoiceOrbStyle.mist =>
      'Um círculo de luz sem borda, com as cores escorrendo',
    CajuiVoiceOrbStyle.pollen =>
      'Uma esfera de pontos dourados girando, que crescem com a voz',
    CajuiVoiceOrbStyle.everlasting =>
      'Fios de capim dourado com a flor na ponta, como no Jalapão',
  };
}
