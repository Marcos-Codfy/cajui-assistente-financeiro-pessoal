/// Em que pé está a voz da Juju no aparelho (BL-135).
enum JujuVoiceState {
  /// O aparelho não fala (web, teste).
  unsupported,

  /// A voz ainda não foi baixada.
  absent,

  /// Baixando.
  downloading,

  /// No aparelho, pronta para falar.
  ready,

  /// O download falhou; dá para tentar de novo.
  failed,
}
