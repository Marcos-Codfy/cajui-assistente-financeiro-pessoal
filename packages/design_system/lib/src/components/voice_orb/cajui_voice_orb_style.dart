/// O desenho do orbe da conversa por voz (07/12/2026). Os cinco usam a
/// mesma paleta ("Pôr do sol no Jalapão") e reagem do mesmo jeito à voz e
/// ao estado; muda só o que se vê.
///
/// Cada desenho é um shader próprio, com os uniforms na mesma ordem: o
/// pintor não sabe qual está desenhando.
enum CajuiVoiceOrbStyle {
  /// Luz líquida girando dentro de uma bola de vidro.
  glass('voice_orb_glass'),

  /// Um círculo sem borda dura, com as cores escorrendo por dentro.
  mist('voice_orb_mist'),

  /// Fios finos de luz contornando um círculo. O padrão do app.
  ribbons('voice_orb_ribbons'),

  /// Uma esfera de pontos dourados girando em 3D.
  pollen('voice_orb_pollen'),

  /// Fios de capim dourado com a flor na ponta, como a sempre-viva.
  everlasting('voice_orb_everlasting');

  new(this._file);

  final String _file;

  /// O desenho de quem ainda não escolheu.
  static const CajuiVoiceOrbStyle standard = ribbons;

  /// Onde o shader deste desenho mora dentro do pacote.
  String get asset => 'packages/design_system/shaders/$_file.frag';
}
