import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A voz da Juju em Ajustes, como no app (09/12/2026): de quem é a voz —
/// a Cla, padrão, treinada com a gravação dela, ou a Dora como segunda
/// opção — e, embaixo, a situação da voz escolhida. A Cla aparece ainda por
/// baixar, como fica no primeiro uso; tocar na Dora troca.
class JujuVoiceRowsReplica extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<JujuVoiceRowsReplica> createState() => _JujuVoiceRowsReplicaState();
}

class _JujuVoiceRowsReplicaState extends State<JujuVoiceRowsReplica> {
  bool _cla = true;

  @override
  Widget build(BuildContext context) => CajuiScreen(
    title: 'Ajustes',
    onBack: () {},
    children: [
      ..._personas(),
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
      const CajuiSectionTitle('Como ela ouve'),
      const CajuiListRow(
        title: 'Baixar o reconhecedor de fala',
        subtitle:
            'A Juju entende melhor e não depende do celular. Baixa uma vez, '
            '671 MB; prefira o Wi-Fi.',
        semanticLabel: 'Reconhecedor de fala, baixar',
      ),
    ],
  );

  List<Widget> _personas() => [
    _persona(
      'Cla',
      'A voz padrão, treinada com a voz da Cla, que autorizou o uso. '
          'Baixa do seu servidor',
      chosen: _cla,
    ),
    _persona(
      'Dora',
      'Fala no próprio celular, sem depender do servidor',
      chosen: !_cla,
    ),
  ];

  Widget _persona(String name, String about, {required bool chosen}) =>
      CajuiListRow(
        title: 'Voz: $name',
        subtitle: about,
        trailing: chosen ? const CajuiIcon(CajuiIconData.check) : null,
        semanticLabel: chosen ? 'Voz $name, em uso' : 'Usar a voz $name',
        onPressed: () => setState(() => _cla = name == 'Cla'),
      );
}
