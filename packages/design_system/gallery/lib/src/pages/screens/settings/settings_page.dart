import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/settings/access_key_variants.dart';
import 'package:gallery/src/pages/screens/settings/help_texts.dart';
import 'package:gallery/src/pages/screens/settings/settings_groups.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// Os Ajustes e a ajuda "Como o Cajui conta", em todos os estados.
class SettingsPage extends StatelessWidget {
  /// Cria a página dos ajustes, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu e o do alto da tela no app.
  static const title = 'Ajustes';

  /// O papel da tela no app.
  static const lead =
      'O que se regula de vez em quando, em quatro grupos: aparência e toque, '
      'a Juju, o que o app faz sozinho e a casa. "Como o Cajui conta" explica '
      'cada número em poucas linhas, com exemplo inventado.';

  @override
  Widget build(BuildContext context) {
    return ScreenStatePage(
      title: title,
      lead: lead,
      variants: variants(),
      initialIndex: initialIndex,
    );
  }

  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> variants() => [
    ScreenVariant(
      label: 'No celular',
      note:
          'Quatro grupos, do que mais se muda ao que menos se muda. Ligar e '
          'desligar vale na hora.',
      builder: (context) => MockScreen(
        title: title,
        back: true,
        children: SettingsGroups.rows(phone: true),
      ),
    ),
    ScreenVariant(
      label: 'Na consulta pela web',
      note:
          'A web só lê: ficam a aparência, a ajuda e, no lugar da chave, o '
          '"Sair", que esquece a entrada deste navegador.',
      builder: (context) => MockScreen(
        title: title,
        back: true,
        children: SettingsGroups.rows(phone: false),
      ),
    ),
    _help(),
    ...AccessKeyVariants.all(),
  ];

  static ScreenVariant _help() => ScreenVariant(
    label: 'Como o Cajui conta',
    note:
        'A ajuda (heurística de ajuda e documentação de Nielsen). O vale '
        'aberto mostra como cada assunto se lê.',
    builder: (context) => MockScreen(
      title: 'Como o Cajui conta',
      back: true,
      children: HelpTexts.screen(context, open: 'Vale alimentação'),
    ),
  );
}
