import 'package:meta/meta.dart';

/// O que a pessoa escolheu e espera encontrar do mesmo jeito amanhã.
///
/// São estas chaves, e só elas: som, vibração, tema, o último mês que
/// ganhou a festa de fechar no verde, os lembretes de vencimento, se o
/// cartão "Primeiros passos" foi dispensado, se a Juju fala as respostas,
/// se fala mais rápido, o desenho do orbe da conversa por voz, se dá para
/// interromper a Juju falando por cima, os avisos dela já dispensados e o
/// modo em que ela responde. Nada aqui é fato
/// financeiro — é preferência —, mas mora no mesmo registro cifrado do
/// resto, porque um segundo lugar para guardar coisa seria um segundo lugar
/// para esquecer de cifrar.
@immutable
final class Preferences {
  /// Cria as preferências. Os padrões são os de quem abre o app pela
  /// primeira vez: som desligado (som inesperado em lugar público
  /// constrange), vibração ligada e tema claro (o que se lê no sol).
  const new({
    this.soundEnabled = false,
    this.hapticsEnabled = true,
    this.dark = false,
    this.celebratedMonth,
    this.remindDueBills = true,
    this.setupDismissed = false,
    this.jujuSpeaks = false,
    this.voiceOrbLook,
    this.jujuBargeIn = false,
    this.jujuPersona,
    this.dismissedHeadsUps = const [],
    this.jujuChatMode,
    this.jujuVoiceMode,
  });

  /// Lê o que foi gravado. Campo que falta volta ao padrão: um registro
  /// gravado por uma versão mais antiga continua servindo.
  factory fromJson(Map<String, Object?> json) => Preferences(
    soundEnabled: json['soundEnabled'] as bool? ?? false,
    hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
    dark: json['dark'] as bool? ?? false,
    celebratedMonth: json['celebratedMonth'] as String?,
    remindDueBills: json['remindDueBills'] as bool? ?? true,
    setupDismissed: json['setupDismissed'] as bool? ?? false,
    jujuSpeaks: json['jujuSpeaks'] as bool? ?? false,
    voiceOrbLook: json['voiceOrbLook'] as String?,
    jujuBargeIn: json['jujuBargeIn'] as bool? ?? false,
    jujuPersona: json['jujuPersona'] as String?,
    dismissedHeadsUps: [
      ...?(json['dismissedHeadsUps'] as List<Object?>?)?.whereType<String>(),
    ],
    jujuChatMode: json['jujuChatMode'] as String?,
    jujuVoiceMode: json['jujuVoiceMode'] as String?,
  );

  /// Se os sons tocam.
  final bool soundEnabled;

  /// Se o toque vibra.
  final bool hapticsEnabled;

  /// Se o tema escuro está ligado.
  final bool dark;

  /// O mês (`2026-10`) que já ganhou a festa do brilho ao fechar no verde:
  /// a festa é uma vez por mês, senão deixaria de significar algo.
  final String? celebratedMonth;

  /// Se o app lembra das contas a vencer (RN-1088). Nasce ligado: o aviso
  /// na véspera é o que evita a multa, e quem não quer desliga em Ajustes.
  final bool remindDueBills;

  /// Se a pessoa dispensou o cartão "Primeiros passos" do Início: o que
  /// falta continua em Ajustes, sem ocupar o Painel (27/11/2026).
  final bool setupDismissed;

  /// Se a Juju lê as respostas em voz alta (BL-135). Nasce desligado, como
  /// o som: voz inesperada em lugar público constrange.
  final bool jujuSpeaks;

  /// O desenho do orbe da conversa por voz, pelo nome (07/12/2026). `null`
  /// é quem nunca escolheu: vê o padrão do design system.
  final String? voiceOrbLook;

  /// Se dá para interromper a Juju falando por cima (BL-141). Nasce
  /// desligado: em aparelho cujo cancelamento de eco deixe passar a voz
  /// dela, ela se interromperia sozinha.
  final bool jujuBargeIn;

  /// De quem é a voz da Juju (BL-144): o nome da voz, ou `null` para a
  /// padrão.
  final String? jujuPersona;

  /// Os avisos da Juju que a pessoa já dispensou (RN-1208).
  final List<String> dismissedHeadsUps;

  /// O modelo da conversa escrita (RN-1209), ou `null` para o de fábrica.
  final String? jujuChatMode;

  /// O modelo da conversa por voz, ou `null` para o de fábrica.
  final String? jujuVoiceMode;

  /// As mesmas preferências com as partes dadas trocadas.
  Preferences copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? dark,
    String? celebratedMonth,
    bool? remindDueBills,
    bool? setupDismissed,
    bool? jujuSpeaks,
    String? voiceOrbLook,
    bool? jujuBargeIn,
    String? jujuPersona,
    List<String>? dismissedHeadsUps,
    String? jujuChatMode,
    String? jujuVoiceMode,
  }) => Preferences(
    soundEnabled: soundEnabled ?? this.soundEnabled,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    dark: dark ?? this.dark,
    celebratedMonth: celebratedMonth ?? this.celebratedMonth,
    remindDueBills: remindDueBills ?? this.remindDueBills,
    setupDismissed: setupDismissed ?? this.setupDismissed,
    jujuSpeaks: jujuSpeaks ?? this.jujuSpeaks,
    voiceOrbLook: voiceOrbLook ?? this.voiceOrbLook,
    jujuBargeIn: jujuBargeIn ?? this.jujuBargeIn,
    jujuPersona: jujuPersona ?? this.jujuPersona,
    dismissedHeadsUps: dismissedHeadsUps ?? this.dismissedHeadsUps,
    jujuChatMode: jujuChatMode ?? this.jujuChatMode,
    jujuVoiceMode: jujuVoiceMode ?? this.jujuVoiceMode,
  );

  /// O que gravar.
  Map<String, Object?> toJson() => {
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'dark': dark,
    'celebratedMonth': ?celebratedMonth,
    'remindDueBills': remindDueBills,
    'setupDismissed': setupDismissed,
    'jujuSpeaks': jujuSpeaks,
    'voiceOrbLook': ?voiceOrbLook,
    'jujuPersona': ?jujuPersona,
    'jujuBargeIn': jujuBargeIn,
    'dismissedHeadsUps': dismissedHeadsUps,
    'jujuChatMode': ?jujuChatMode,
    'jujuVoiceMode': ?jujuVoiceMode,
  };

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.soundEnabled == soundEnabled &&
      other.hapticsEnabled == hapticsEnabled &&
      other.dark == dark &&
      other.celebratedMonth == celebratedMonth &&
      other.remindDueBills == remindDueBills &&
      other.setupDismissed == setupDismissed &&
      other.jujuSpeaks == jujuSpeaks &&
      other.voiceOrbLook == voiceOrbLook &&
      other.jujuBargeIn == jujuBargeIn &&
      other.jujuChatMode == jujuChatMode &&
      other.jujuVoiceMode == jujuVoiceMode;

  @override
  int get hashCode => Object.hash(
    soundEnabled,
    hapticsEnabled,
    dark,
    celebratedMonth,
    remindDueBills,
    setupDismissed,
    jujuSpeaks,
    voiceOrbLook,
    jujuBargeIn,
    jujuChatMode,
    jujuVoiceMode,
  );
}
