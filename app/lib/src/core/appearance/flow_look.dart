import 'package:cajui/src/core/appearance/block_look.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O nome e a cor de cada grupo do "Para onde foi", os mesmos no Início, em
/// Meu mês e na planilha.
abstract final class FlowLook {
  /// O nome de [group].
  static String nameOf(FlowGroup group) => switch (group) {
    FlowGroup.fixed => 'Contas fixas',
    FlowGroup.subscription => 'Assinaturas',
    FlowGroup.groceries => 'Supermercado',
    FlowGroup.daily => 'Dia a dia',
    FlowGroup.debt => 'Dívidas e parcelas',
    FlowGroup.cardUndetailed => 'Fatura sem detalhe',
    FlowGroup.savings => 'Guardado em metas',
  };

  /// A cor de [group], do design system.
  static Color colorOf(FlowGroup group, CajuiColors colors) => switch (group) {
    FlowGroup.fixed => BlockLook.colorOf(Block.fixed, colors),
    FlowGroup.subscription => BlockLook.colorOf(Block.subscription, colors),
    FlowGroup.groceries => colors.brand.gold,
    FlowGroup.daily => BlockLook.colorOf(Block.variable, colors),
    FlowGroup.debt => BlockLook.colorOf(Block.debt, colors),
    FlowGroup.cardUndetailed => colors.text.faint,
    FlowGroup.savings => colors.intent.info,
  };
}
