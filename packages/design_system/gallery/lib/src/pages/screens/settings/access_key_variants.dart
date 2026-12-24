import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// A "Chave de acesso", que abre de Ajustes no celular.
///
/// A chave mostrada é inventada: a de verdade nunca sai do celular nem do
/// servidor.
abstract final class AccessKeyVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _key(
      'Chave escondida',
      'A chave abre escondida: quem olha a tela por cima do ombro não a lê. '
          '"Copiar" funciona sem mostrar.',
      shown: false,
    ),
    _key(
      'Chave à mostra',
      'Mostrar é um toque, e o mesmo botão esconde de novo.',
      shown: true,
    ),
    _missing(),
  ];

  static const _title = 'Chave de acesso';
  static const _sample = 'cj_exemplo_4f9a27c1e8b3d605';

  static Widget _muted(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Text(
      text,
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }

  static ScreenVariant _key(String label, String note, {required bool shown}) =>
      ScreenVariant(
        label: label,
        note: note,
        builder: (context) => CajuiScreen(
          title: _title,
          onBack: DemoNav.pop(context),
          children: [
            _muted(
              context,
              'É com ela que este celular, o outro e a consulta na web '
              'falam com o seu servidor. Para entrar na web de um '
              'computador novo, copie e cole lá.',
            ),
            ..._secret(context, shown: shown),
          ],
        ),
      );

  static List<Widget> _secret(BuildContext context, {required bool shown}) => [
    const SizedBox(height: CajuiSpacing.xl),
    Text(
      shown ? _sample : '•' * 24,
      style: CajuiTheme.of(context).typography.body,
    ),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiButton(label: 'Copiar', expand: true, onPressed: () {}),
    const SizedBox(height: CajuiSpacing.sm),
    CajuiButton(
      label: shown ? 'Esconder' : 'Mostrar',
      variant: CajuiButtonVariant.ghost,
      expand: true,
      onPressed: () {},
    ),
  ];

  static ScreenVariant _missing() => ScreenVariant(
    label: 'Sem chave',
    note:
        'O app de demonstração funciona sozinho, sem servidor: no lugar da '
        'chave, a explicação.',
    builder: (context) => CajuiScreen(
      title: _title,
      onBack: DemoNav.pop(context),
      children: [
        _muted(
          context,
          'Este app foi montado sem a chave de acesso: ele funciona sozinho, '
          'sem servidor. O APK de uso vem com ela.',
        ),
      ],
    ),
  );
}
