import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A voz da Juju em Ajustes, como no app (08/12/2026): de quem é a voz —
/// a Dora, padrão, ou a Cla, treinada com a gravação dela — e, embaixo, a
/// situação da voz escolhida. Aqui tocar também troca, e a Cla aparece
/// ainda por baixar, como fica para quem acabou de escolhê-la.
class JujuVoiceRowsReplica extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<JujuVoiceRowsReplica> createState() => _JujuVoiceRowsReplicaState();
}

class _JujuVoiceRowsReplicaState extends State<JujuVoiceRowsReplica> {
  bool _cla = false;

  @override
  Widget build(BuildContext context) => CajuiScreen(
    title: 'Ajustes',
    onBack: () {},
    children: [
      _persona('Dora', 'A voz padrão, que vem com o app', chosen: !_cla),
      _persona(
        'Cla',
        'Treinada com a voz da Cla, que autorizou o uso. Baixa do seu servidor',
        chosen: _cla,
      ),
      if (_cla)
        const CajuiListRow(
          title: 'Voz da Juju',
          subtitle:
              'A Juju lê as respostas em voz alta, sem internet. '
              'Baixa uma vez, 70 MB.',
          semanticLabel: 'Voz da Juju, baixar',
        )
      else
        const CajuiListRow(
          title: 'Juju fala sempre',
          subtitle:
              'Pergunta falada já volta falada. Ligue para ela falar '
              'também o que você digita.',
        ),
    ],
  );

  Widget _persona(String name, String about, {required bool chosen}) =>
      CajuiListRow(
        title: 'Voz: $name',
        subtitle: about,
        trailing: chosen ? const CajuiIcon(CajuiIconData.check) : null,
        semanticLabel: chosen ? 'Voz $name, em uso' : 'Usar a voz $name',
        onPressed: () => setState(() => _cla = name == 'Cla'),
      );
}
