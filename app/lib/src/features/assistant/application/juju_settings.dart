import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/appearance/appearance_controller.dart';
import 'package:cajui/src/core/feedback/sound_settings_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/setting_change.dart';
import 'package:cajui/src/features/assistant/application/voice_orb_look.dart';
import 'package:cajui/src/features/reminders/application/reminders_switch.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Os ajustes que a Juju muda a pedido (RN-1206), pelos mesmos controles da
/// tela de Ajustes: o que muda aqui muda lá, e continua valendo amanhã.
class JujuSettings {
  /// Cria o caso de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem os ajustes.
  final Ref ref;

  static const _dark = 'escuro';
  static const _light = 'claro';

  /// O desenho do orbe como a conversa o chama, e como o app o guarda.
  static const Map<String, CajuiVoiceOrbStyle> orbs = {
    'vidro': CajuiVoiceOrbStyle.glass,
    'nevoa': CajuiVoiceOrbStyle.mist,
    'fios': CajuiVoiceOrbStyle.ribbons,
    'polen': CajuiVoiceOrbStyle.pollen,
    'sempre_viva': CajuiVoiceOrbStyle.everlasting,
  };

  /// O valor de [setting] agora.
  String valueOf(AppSetting setting) => ref.read(settingValueProvider(setting));

  /// Muda [setting] para [value], e devolve o que mudou.
  SettingChange change(AppSetting setting, String value) {
    final before = valueOf(setting);
    final enabled = value == AppSetting.on;
    switch (setting) {
      case AppSetting.theme:
        ref.read(appearanceProvider.notifier).setDark(enabled: value == _dark);
      case AppSetting.sounds:
        ref.read(soundSettingsProvider.notifier).setSound(enabled: enabled);
      case AppSetting.haptics:
        ref.read(soundSettingsProvider.notifier).setHaptics(enabled: enabled);
      case AppSetting.reminders:
        ref.read(remindersEnabledProvider.notifier).set(enabled: enabled);
      case AppSetting.readsAloud:
        ref.read(jujuVoicePrefsProvider.notifier).setAlways(enabled: enabled);
      case AppSetting.bargeIn:
        ref.read(jujuVoicePrefsProvider.notifier).setBargeIn(enabled: enabled);
      case AppSetting.orb:
        final style = orbs[value];
        if (style == null) break;
        ref.read(voiceOrbLookProvider.notifier).choose(style.name);
      case AppSetting.chatMode:
        _choose(JujuChannel.chat, value);
      case AppSetting.voiceMode:
        _choose(JujuChannel.voice, value);
    }
    return SettingChange(setting: setting, before: before, after: value);
  }

  void _choose(JujuChannel channel, String value) {
    final mode = JujuMode.parse(value);
    if (mode == null) return;
    ref.read(jujuModeProvider(channel).notifier).choose(mode);
  }
}

/// Os ajustes que a Juju muda.
final jujuSettingsProvider = Provider<JujuSettings>(JujuSettings.new);

/// O valor de cada ajuste, que muda junto com ele: o cartão da conversa
/// continua certo quando a pessoa troca o ajuste em outro lugar.
final ProviderFamily<String, AppSetting> settingValueProvider = Provider
    .autoDispose
    .family(_now);

String _now(Ref ref, AppSetting setting) => switch (setting) {
  AppSetting.theme =>
    ref.watch(appearanceProvider) ? JujuSettings._dark : JujuSettings._light,
  AppSetting.sounds => _switch(ref.watch(soundSettingsProvider).soundEnabled),
  AppSetting.haptics => _switch(
    ref.watch(soundSettingsProvider).hapticsEnabled,
  ),
  AppSetting.reminders => _switch(ref.watch(remindersEnabledProvider)),
  AppSetting.readsAloud => _switch(ref.watch(jujuVoicePrefsProvider).always),
  AppSetting.bargeIn => _switch(ref.watch(jujuVoicePrefsProvider).bargeIn),
  AppSetting.orb => _orb(ref.watch(voiceOrbLookProvider)),
  AppSetting.chatMode => ref.watch(jujuModeProvider(JujuChannel.chat)).wire,
  AppSetting.voiceMode => ref.watch(jujuModeProvider(JujuChannel.voice)).wire,
};

String _switch(bool enabled) => enabled ? AppSetting.on : AppSetting.off;

/// Quem nunca escolheu está com o desenho padrão.
String _orb(String? saved) =>
    JujuSettings.orbs.entries
        .where((each) => each.value.name == saved)
        .firstOrNull
        ?.key ??
    JujuSettings.orbs.keys.first;
