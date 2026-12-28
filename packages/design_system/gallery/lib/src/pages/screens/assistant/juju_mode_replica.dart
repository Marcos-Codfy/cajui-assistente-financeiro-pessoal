import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A tela "Modo da Juju" de Ajustes, como no app (28/12/2026): quatro modos,
/// cada um com o que se ganha e o que se perde. Tocar já troca.
class JujuModeReplica extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<JujuModeReplica> createState() => _JujuModeReplicaState();
}

class _JujuModeReplicaState extends State<JujuModeReplica> {
  String _current = 'Padrão';

  static const Map<String, String> _modes = {
    'Padrão':
        'Pro na conversa escrita e Flash na conversa por voz. É como o app já '
        'vem.',
    'Juju Flash':
        'Responde mais rápido. Bom para lançar gastos, pagar contas e '
        'perguntas diretas. As análises saem mais simples.',
    'Juju Pro':
        'Pensa melhor: análises, comparações e planos mais completos. Demora '
        'mais para responder, o que se nota na voz, e gasta mais crédito da '
        'IA.',
    'Inteligente':
        'A escolha é feita a cada pergunta: Flash no que é simples, Pro no que '
        'pede análise. Se no meio a Juju perceber que precisa pensar mais, '
        'ela troca sozinha.',
  };

  @override
  Widget build(BuildContext context) => CajuiScreen(
    title: 'Modo da Juju',
    onBack: () {},
    children: [
      for (final MapEntry(key: name, value: about) in _modes.entries)
        CajuiListRow(
          title: name,
          subtitle: about,
          trailing: name == _current
              ? const CajuiIcon(CajuiIconData.check)
              : null,
          semanticLabel: name == _current ? '$name, em uso' : name,
          onPressed: () => setState(() => _current = name),
        ),
    ],
  );
}
