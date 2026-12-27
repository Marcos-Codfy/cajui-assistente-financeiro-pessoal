import 'package:api_contract/api_contract.dart';

/// O nome de cada ajuste e de cada valor, como a conversa os escreve.
abstract final class SettingWords {
  /// O nome de [setting], como na tela de Ajustes.
  static String title(AppSetting setting) => switch (setting) {
    AppSetting.theme => 'Tema',
    AppSetting.sounds => 'Sons',
    AppSetting.haptics => 'Vibração',
    AppSetting.reminders => 'Lembrar das contas a vencer',
    AppSetting.readsAloud => 'Juju fala as respostas',
    AppSetting.bargeIn => 'Interromper falando',
    AppSetting.orb => 'Desenho da conversa por voz',
  };

  /// O nome de [value].
  static String value(String value) => switch (value) {
    'claro' => 'Claro',
    'escuro' => 'Escuro',
    'vidro' => 'Esfera de vidro',
    'nevoa' => 'Névoa de luz',
    'fios' => 'Fitas de luz',
    'polen' => 'Globo de pólen',
    'sempre_viva' => 'Sempre-viva',
    AppSetting.on => 'Ligado',
    AppSetting.off => 'Desligado',
    _ => value,
  };
}
