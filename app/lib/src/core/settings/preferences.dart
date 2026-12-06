import 'package:meta/meta.dart';

/// O que a pessoa escolheu e espera encontrar do mesmo jeito amanhã.
///
/// São sete chaves, e só elas: som, vibração, tema, o último mês que
/// ganhou a festa de fechar no verde, os lembretes de vencimento, se o
/// cartão "Primeiros passos" foi dispensado e se a Juju fala as respostas. Nada aqui é fato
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

  /// As mesmas preferências com as partes dadas trocadas.
  Preferences copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? dark,
    String? celebratedMonth,
    bool? remindDueBills,
    bool? setupDismissed,
    bool? jujuSpeaks,
  }) => Preferences(
    soundEnabled: soundEnabled ?? this.soundEnabled,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    dark: dark ?? this.dark,
    celebratedMonth: celebratedMonth ?? this.celebratedMonth,
    remindDueBills: remindDueBills ?? this.remindDueBills,
    setupDismissed: setupDismissed ?? this.setupDismissed,
    jujuSpeaks: jujuSpeaks ?? this.jujuSpeaks,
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
      other.jujuSpeaks == jujuSpeaks;

  @override
  int get hashCode => Object.hash(
    soundEnabled,
    hapticsEnabled,
    dark,
    celebratedMonth,
    remindDueBills,
    setupDismissed,
    jujuSpeaks,
  );
}
