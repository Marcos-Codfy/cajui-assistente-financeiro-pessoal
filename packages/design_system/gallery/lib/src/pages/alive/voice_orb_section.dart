import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/shell/gallery_section.dart';

/// O orbe da conversa por voz nos cinco desenhos e nos quatro estados, com
/// uma voz de mentira para ver cada um reagir.
class VoiceOrbSection extends StatefulWidget {
  /// Cria a seção.
  const new({super.key});

  @override
  State<VoiceOrbSection> createState() => _VoiceOrbSectionState();
}

class _VoiceOrbSectionState extends State<VoiceOrbSection>
    with SingleTickerProviderStateMixin {
  CajuiVoiceMood _mood = CajuiVoiceMood.listening;
  CajuiVoiceOrbStyle _style = CajuiVoiceOrbStyle.standard;

  /// A voz de mentira: duas ondas que se cruzam, como sílabas.
  late final AnimationController _voice = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  static const Map<CajuiVoiceMood, String> _labels = {
    CajuiVoiceMood.idle: 'Parada',
    CajuiVoiceMood.listening: 'Ouvindo',
    CajuiVoiceMood.thinking: 'Pensando',
    CajuiVoiceMood.speaking: 'Falando',
  };

  static const Map<CajuiVoiceOrbStyle, String> _styles = {
    CajuiVoiceOrbStyle.ribbons: 'Fitas de luz',
    CajuiVoiceOrbStyle.glass: 'Esfera de vidro',
    CajuiVoiceOrbStyle.mist: 'Névoa de luz',
    CajuiVoiceOrbStyle.pollen: 'Globo de pólen',
    CajuiVoiceOrbStyle.everlasting: 'Sempre-viva',
  };

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  double _level() {
    if (_mood == CajuiVoiceMood.idle || _mood == CajuiVoiceMood.thinking) {
      return 0;
    }
    final t = _voice.value * 6;
    final wave = math.sin(t * 5.3) * math.sin(t * 2.1 + 1) * 0.8;
    return (0.2 + math.max(0, wave)).clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Orbe da conversa por voz',
      description:
          'Cinco desenhos com a mesma paleta, o pôr do sol no Jalapão; a '
          'pessoa escolhe o dela em Ajustes, e as Fitas de luz são o padrão. '
          'Todos crescem com a voz de quem fala, mudam de ritmo quando a Juju '
          'pensa e pulsam quando ela fala. Alguns seguem o dedo ou o mouse. '
          'Roda na GPU; fora do movimento completo, anda a um terço da '
          'velocidade.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(_styles, _style, (style) => _style = style),
          const SizedBox(height: CajuiSpacing.sm),
          _row(_labels, _mood, (mood) => _mood = mood),
          const SizedBox(height: CajuiSpacing.lg),
          _stage(),
        ],
      ),
    );
  }

  /// Uma fileira de chips: os desenhos ou os estados.
  Widget _row<T>(Map<T, String> labels, T current, ValueSetter<T> pick) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final MapEntry(key: value, value: label) in labels.entries)
        CajuiChip(
          label: label,
          selected: current == value,
          onSelected: (_) => setState(() => pick(value)),
        ),
    ],
  );

  /// O orbe sobre a noite da tela de conversa.
  Widget _stage() => DecoratedBox(
    decoration: const BoxDecoration(
      color: CajuiDuskPalette.night,
      borderRadius: BorderRadius.all(CajuiRadius.xl),
    ),
    child: SizedBox.square(
      dimension: 300,
      child: AnimatedBuilder(
        animation: _voice,
        builder: (context, _) => CajuiVoiceOrb(
          mood: _mood,
          style: _style,
          level: _level(),
          semanticLabel: 'Orbe da Juju: ${_labels[_mood]}',
        ),
      ),
    ),
  );
}
