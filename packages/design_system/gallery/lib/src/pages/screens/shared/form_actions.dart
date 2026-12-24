import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';

/// Os botões de um cadastro, como no app: "Guardar" preso no pé e, só ao
/// corrigir, o "Apagar" no fim dos campos.
abstract final class FormActions {
  /// O "Guardar", que fecha a tela. Sem [ready], fica desligado.
  static Widget save({bool ready = true}) => Builder(
    builder: (context) => CajuiButton(
      label: 'Guardar',
      icon: CajuiIconData.check,
      expand: true,
      onPressed: ready ? DemoNav.pop(context) : null,
    ),
  );

  /// O "Apagar" com o nome do que some. No app, volta para a tela de antes
  /// e deixa desfazer.
  static Widget remove(String label) => Builder(
    builder: (context) => CajuiButton(
      label: label,
      icon: CajuiIconData.trash,
      variant: CajuiButtonVariant.ghost,
      expand: true,
      onPressed: DemoNav.pop(context),
    ),
  );
}
