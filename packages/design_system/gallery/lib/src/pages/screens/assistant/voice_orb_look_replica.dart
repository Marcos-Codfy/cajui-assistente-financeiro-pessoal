import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A tela "Visual do orbe" de Ajustes, como no app (07/12/2026): a prévia
/// viva no alto e os cinco desenhos embaixo. Aqui a escolha também troca a
/// prévia na hora.
class VoiceOrbLookReplica extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<VoiceOrbLookReplica> createState() => _VoiceOrbLookReplicaState();
}

class _VoiceOrbLookReplicaState extends State<VoiceOrbLookReplica> {
  CajuiVoiceOrbStyle _current = CajuiVoiceOrbStyle.standard;

  static const Map<CajuiVoiceOrbStyle, (String, String)> _names = {
    CajuiVoiceOrbStyle.ribbons: (
      'Fitas de luz',
      'Fios de luz em volta de um círculo, que ondulam com a voz',
    ),
    CajuiVoiceOrbStyle.glass: (
      'Esfera de vidro',
      'Uma bola de vidro com luz líquida girando dentro',
    ),
    CajuiVoiceOrbStyle.mist: (
      'Névoa de luz',
      'Um círculo de luz sem borda, com as cores escorrendo',
    ),
    CajuiVoiceOrbStyle.pollen: (
      'Globo de pólen',
      'Uma esfera de pontos dourados girando, que crescem com a voz',
    ),
    CajuiVoiceOrbStyle.everlasting: (
      'Sempre-viva',
      'Fios de capim dourado com a flor na ponta, como no Jalapão',
    ),
  };

  @override
  Widget build(BuildContext context) {
    return CajuiScreen(
      title: 'Visual do orbe',
      onBack: () {},
      children: [
        _preview(),
        for (final MapEntry(key: style, value: (name, about)) in _names.entries)
          CajuiListRow(
            title: name,
            subtitle: about,
            trailing: style == _current
                ? const CajuiIcon(CajuiIconData.check)
                : null,
            semanticLabel: style == _current ? '$name, em uso' : name,
            onPressed: () => setState(() => _current = style),
          ),
      ],
    );
  }

  Widget _preview() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: CajuiDuskPalette.night,
            borderRadius: BorderRadius.all(CajuiRadius.xl),
          ),
          child: CajuiVoiceOrb(
            mood: CajuiVoiceMood.speaking,
            style: _current,
            semanticLabel: 'Prévia do orbe: ${_names[_current]!.$1}',
          ),
        ),
      ),
    ),
  );
}
