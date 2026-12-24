import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os quatro grupos dos Ajustes, na ordem do uso: o que se vê e se sente, a
/// Juju, o que o app faz sozinho e a casa.
abstract final class SettingsGroups {
  /// As linhas da tela. Na web, que só lê, somem os grupos do celular e a
  /// chave dá lugar ao "Sair".
  static List<Widget> rows({required bool phone}) => [
    ..._group('Aparência e toque', [
      const _Toggle('Tema escuro', 'O app abre no claro'),
      const _Toggle('Sons', 'Ao salvar e confirmar', startsOn: true),
      const _Toggle('Vibração', 'Um toque leve em cada ação', startsOn: true),
    ]),
    if (phone) ...[
      ..._group('Juju', [
        _opens('Voz da Juju', 'Tipo de voz, visual do orbe e espaço usado'),
        const _Toggle(
          'Interromper falando',
          'Fale por cima e ela para',
          startsOn: true,
        ),
      ]),
      ..._group('Automático', [
        const _Toggle(
          'Ler avisos do banco',
          'Compra e Pix entram sozinhos, e dá para desfazer',
          startsOn: true,
        ),
        const _Toggle(
          'Lembrar de contas',
          'Avisa antes do vencimento',
          startsOn: true,
        ),
      ]),
    ],
    ..._group('Casa e ajuda', _house(phone: phone)),
  ];

  static List<Widget> _house({required bool phone}) => [
    if (phone) ...[
      _opens('Nomes da casa', 'Pix entre vocês não conta como gasto'),
      _opens(
        'Chave de acesso',
        'Para entrar na consulta pela web',
        route: DemoRoute.accessKey,
      ),
    ],
    _opens(
      'Como o Cajui conta',
      'Saldo, falta pagar, vale e cartão',
      route: DemoRoute.help,
    ),
    if (!phone)
      CajuiListRow(
        title: 'Sair',
        subtitle:
            'Este navegador esquece a entrada; para voltar, o código do '
            'autenticador',
        semanticLabel: 'Sair deste navegador',
        onPressed: () {},
      ),
  ];

  static List<Widget> _group(String title, List<Widget> rows) => [
    CajuiSectionTitle(title),
    ...rows,
  ];

  /// A linha que abre outra tela. Sem [route], a tela não está na gallery, e
  /// o toque fica parado.
  static Widget _opens(String title, String subtitle, {DemoRoute? route}) =>
      Builder(
        builder: (context) => CajuiListRow(
          title: title,
          subtitle: subtitle,
          trailing: const CajuiIcon(CajuiIconData.chevronRight),
          semanticLabel: '$title, abrir',
          onPressed: route == null ? () {} : DemoNav.to(context, route),
        ),
      );
}

/// Um ajuste que liga e desliga na hora, sem botão de salvar.
class _Toggle extends StatefulWidget {
  const new(this.title, this.subtitle, {this.startsOn = false});

  final String title;
  final String subtitle;
  final bool startsOn;

  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState extends State<_Toggle> {
  late bool _on = widget.startsOn;

  @override
  Widget build(BuildContext context) => CajuiListRow(
    title: widget.title,
    subtitle: widget.subtitle,
    trailing: CajuiSwitch(
      value: _on,
      semanticLabel: widget.title,
      onChanged: (on) => setState(() => _on = on),
    ),
  );
}
