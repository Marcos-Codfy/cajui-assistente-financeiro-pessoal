import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// A barra do pé do app, com as duas áreas: Conversar (a Juju) e Painel.
///
/// No app ela fica embaixo das duas telas principais. Sem ela, a gallery
/// mostrava o Painel e a Juju como se fossem telas soltas.
abstract final class AppTabs {
  /// A Juju, à esquerda na barra.
  static const chat = 0;

  /// O Painel, à direita.
  static const panel = 1;

  static const _destinations = [
    CajuiNavDestination(icon: CajuiIconData.chat, label: 'Conversar'),
    CajuiNavDestination(icon: CajuiIconData.wallet, label: 'Painel'),
  ];

  /// Os mesmos [variants], com a barra embaixo e a aba [selected] marcada.
  /// Vale também para a consulta pela web: no app ela usa a mesma casca.
  static List<ScreenVariant> wrap(
    List<ScreenVariant> variants, {
    required int selected,
  }) => [
    for (final variant in variants)
      ScreenVariant(
        label: variant.label,
        note: variant.note,
        moving: variant.moving,
        builder: (context) => Column(
          children: [
            Expanded(child: variant.builder(context)),
            CajuiNavBar(
              destinations: _destinations,
              selectedIndex: selected,
              onSelected: (index) => DemoNav.to(
                context,
                index == chat ? DemoRoute.juju : DemoRoute.panel,
              )(),
            ),
          ],
        ),
      ),
  ];
}
