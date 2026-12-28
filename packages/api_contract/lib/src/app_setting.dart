/// Os ajustes que a Juju pode mudar pela conversa (RN-1206).
///
/// A lista é fechada de propósito: a chave de acesso e as permissões do
/// Android ficam de fora, e só mudam pela mão da pessoa.
enum AppSetting {
  /// Claro ou escuro.
  theme('tema', ['claro', 'escuro']),

  /// Os sons do app.
  sounds('sons'),

  /// A vibração de cada ação.
  haptics('vibracao'),

  /// Os lembretes de conta a vencer.
  reminders('lembretes'),

  /// Se ela lê em voz alta também o que foi digitado.
  readsAloud('ler_respostas'),

  /// Se dá para interrompê-la falando por cima.
  bargeIn('interromper_falando'),

  /// O desenho do orbe da conversa por voz.
  orb('orbe', ['vidro', 'nevoa', 'fios', 'polen', 'sempre_viva']),

  /// Qual modelo de IA responde (RN-1209): os valores de `JujuMode`.
  mode('modo_da_juju', ['padrao', 'flash', 'pro', 'inteligente']);

  new(this.wire, [this.options = const [on, off]]);

  /// Ligado, nos ajustes que são uma chave.
  static const on = 'ligado';

  /// Desligado.
  static const off = 'desligado';

  /// Como o ajuste viaja.
  final String wire;

  /// Os valores que ele aceita.
  final List<String> options;

  /// O ajuste escrito como [wire]; `null` quando não existe.
  static AppSetting? parse(Object? wire) =>
      values.where((setting) => setting.wire == wire).firstOrNull;
}
