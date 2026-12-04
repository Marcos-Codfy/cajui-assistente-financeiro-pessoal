import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// O pé do Painel, como no app: lançar o que saiu e, ao lado, registrar o
/// que entrou. Rótulos curtos e de mesma largura, para caberem lado a lado
/// no celular sem cortar.
class HomeActions extends StatelessWidget {
  /// Cria os dois botões.
  const new({super.key});

  /// Acima disto a fonte do sistema está grande demais para os dois rótulos
  /// lado a lado: eles empilham, como no app.
  static const double _stackFrom = 1.15;

  @override
  Widget build(BuildContext context) {
    final spent = CajuiButton(
      label: 'Gastei',
      icon: CajuiIconData.plus,
      expand: true,
      onPressed: DemoNav.to(context, DemoRoute.newSpend),
    );
    final received = CajuiButton(
      label: 'Recebi',
      variant: CajuiButtonVariant.secondary,
      expand: true,
      onPressed: DemoNav.to(context, DemoRoute.income),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > _stackFrom) {
      return Column(spacing: CajuiSpacing.sm, children: [spent, received]);
    }
    return Row(
      spacing: CajuiSpacing.sm,
      children: [
        Expanded(child: spent),
        Expanded(child: received),
      ],
    );
  }
}
