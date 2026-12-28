import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/juju_composer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/shared/sheet_over.dart';

/// A escolha do modelo no chat, como no app (28/12/2026): a pílula embaixo
/// do campo abre três opções, cada uma com o que se ganha e o que se perde.
/// Tocar escolhe e fecha.
class JujuModeReplica extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<JujuModeReplica> createState() => _JujuModeReplicaState();
}

class _JujuModeReplicaState extends State<JujuModeReplica> {
  static const _standard = 'Juju Pro';
  String _current = _standard;

  static const Map<String, String> _modes = {
    'Juju Flash':
        'Responde mais rápido. Bom para lançar gastos, pagar contas e '
        'perguntas diretas. As análises saem mais simples.',
    'Juju Pro':
        'Pensa melhor: análises, comparações e planos mais completos. Demora '
        'mais para responder, o que se nota na voz, e gasta mais crédito da '
        'IA.',
    'Inteligente':
        'A escolha é feita a cada pergunta: Flash no que é simples, Pro em '
        'análise e configuração. Se no meio a Juju perceber que precisa '
        'pensar mais, ela troca sozinha.',
  };

  @override
  Widget build(BuildContext context) => SheetOver(
    screen: (show) => JujuScreen(
      footer: JujuComposer(writing: true, model: _current, onModel: show),
      children: const [
        CajuiChatBubble(
          'Oi! O que você quer saber do seu mês?',
          speaker: JujuScreen.speaker,
        ),
      ],
    ),
    sheet: (close) => CajuiSheet(
      title: 'Modelo do chat',
      children: [
        for (final MapEntry(key: name, value: about) in _modes.entries)
          _option(name, about, close),
        const SizedBox(height: CajuiSpacing.lg),
      ],
    ),
  );

  Widget _option(String name, String about, VoidCallback close) {
    final selected = name == _current;
    return CajuiListRow(
      title: name == _standard ? '$name · padrão' : name,
      subtitle: about,
      trailing: selected ? const CajuiIcon(CajuiIconData.check) : null,
      semanticLabel: selected ? '$name, em uso' : name,
      onPressed: () {
        setState(() => _current = name);
        close();
      },
    );
  }
}
