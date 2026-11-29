import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// O cartão "N comprovantes para conferir", no alto de Lançamentos: os
/// comprovantes lidos que ainda esperam um toque.
///
/// Fica à vista, com contagem, porque comprovante esperando não conta em
/// indicador nenhum (RN-721): esquecido aqui, é uma compra que o mês não
/// viu.
class PendingCapturesScreen extends StatelessWidget {
  /// Cria a tela com o cartão.
  const new({super.key});

  /// O nome do lugar e o dia em que chegou, como o cartão diz.
  static const _pending = [
    ('Mercado Boa Compra', 'chegou hoje'),
    ('Drogaria Central', 'chegou ontem'),
    ('Posto Buriti', 'chegou seg., 12 de out.'),
  ];

  @override
  Widget build(BuildContext context) {
    return MockScreen(
      title: 'Lançamentos',
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: CajuiSpacing.xl),
          child: CajuiCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${_pending.length} comprovantes para conferir',
                  style: CajuiTheme.of(context).typography.bodyStrong,
                ),
                const SizedBox(height: CajuiSpacing.sm),
                for (final (name, arrived) in _pending)
                  CajuiListRow(
                    title: name,
                    subtitle: arrived,
                    semanticLabel: 'Conferir $name',
                    trailing: const CajuiIcon(CajuiIconData.chevronRight),
                    onPressed: () {},
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
