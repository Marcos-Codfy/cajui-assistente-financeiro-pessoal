import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/shell/gallery_section.dart';

/// O orbe da conversa por voz, nos quatro estados, com uma voz de mentira
/// para ver a borda e as ondas reagirem.
class VoiceOrbSection extends StatefulWidget {
  /// Cria a seção.
  const new({super.key});

  @override
  State<VoiceOrbSection> createState() => _VoiceOrbSectionState();
}

class _VoiceOrbSectionState extends State<VoiceOrbSection>
    with SingleTickerProviderStateMixin {
  CajuiVoiceMood _mood = CajuiVoiceMood.listening;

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
          'O sol baixo do cerrado atravessando o capim dourado do Jalapão. '
          'Ouvindo, a borda pulsa com a voz; pensando, os fios dourados giram; '
          'falando, ondas saem da borda. Passe o dedo ou o mouse por cima: '
          'ele segue o toque. Roda na GPU; fora do movimento completo, anda '
          'a um terço da velocidade.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _chips(),
          const SizedBox(height: CajuiSpacing.lg),
          _stage(),
        ],
      ),
    );
  }

  Widget _chips() => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final MapEntry(key: mood, value: label) in _labels.entries)
        CajuiChip(
          label: label,
          selected: _mood == mood,
          onSelected: (_) => setState(() => _mood = mood),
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
          level: _level(),
          semanticLabel: 'Orbe da Juju: ${_labels[_mood]}',
        ),
      ),
    ),
  );
}
