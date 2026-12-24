import 'package:design_system/src/components/credit_card/cajui_card_skin.dart';
import 'package:design_system/src/tokens/semantic/cajui_colors.dart';
import 'package:flutter/widgets.dart';

/// Como uma cor de cartão se pinta no tema em vigor.
///
/// A cor de sempre não tem tom próprio: ela é o tom de ação do tema. Juntar
/// essa exceção aqui evita que cada desenho do cartão a repita — e que um
/// deles esqueça.
extension CardSkinLook on CajuiCardSkin {
  /// O gradiente do plástico, do alto à esquerda para baixo à direita.
  LinearGradient gradientIn(CajuiColors colors) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      top ?? colors.action.primary,
      bottom ?? colors.action.primaryPressed,
    ],
  );

  /// A tinta sobre o plástico.
  Color inkIn(CajuiColors colors) =>
      this == CajuiCardSkin.cajui ? colors.text.onAction : inkOn;
}
