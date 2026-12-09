/// De quem é a voz da Juju (BL-144).
///
/// A Dora é a voz pública do Kokoro, baixada do pacote do sherpa-onnx. As
/// outras são vozes treinadas a partir da gravação de uma pessoa que
/// autorizou o uso só neste app: descem do servidor da casa, com a chave,
/// e por isso só existem para quem tem servidor.
enum JujuPersona {
  /// A voz padrão, a `pf_dora` do Kokoro.
  dora('dora'),

  /// A voz da Cla, treinada no Piper a partir da gravação dela.
  cla('cla');

  new(this.id);

  /// O nome que o lado nativo e o servidor entendem.
  final String id;

  /// A voz de quem ainda não escolheu, no app de uso: a Cla (09/12/2026).
  static const JujuPersona standard = cla;

  /// Se a voz desce do servidor da casa, e não do pacote público.
  bool get fromServer => this != dora;

  /// A voz gravada com o nome [id]; nome desconhecido volta ao padrão, como
  /// uma preferência gravada por uma versão que tinha outra voz.
  static JujuPersona of(String? id, {JujuPersona fallback = standard}) =>
      values.firstWhere((persona) => persona.id == id, orElse: () => fallback);
}
