import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_date_section.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// "Dinheiro que entrou": o comprovante de um Pix recebido vira entrada, e
/// nunca despesa (RN-758).
///
/// Já vem dizendo se parece o salário do mês: o salário lançado como avulso
/// contaria por cima do esperado, e a renda do mês dobraria.
class IncomeCaptureScreen extends StatelessWidget {
  /// Cria a tela de um Pix recebido de [cents].
  const new({required this.cents, required this.salary, super.key});

  /// O valor lido.
  final int cents;

  /// O salário que o valor e o dia parecem ser.
  final String salary;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return MockScreen(
      back: true,
      title: 'Dinheiro que entrou',
      footer: _footer(),
      children: [
        Text(
          'Li um comprovante de dinheiro recebido. Ele entra na renda do mês, '
          'e não nos gastos.',
          style: theme.typography.body.copyWith(color: theme.colors.text.muted),
        ),
        const SizedBox(height: CajuiSpacing.xl),
        CajuiAmountField(
          label: 'Valor',
          initialCents: cents,
          onChanged: (_) {},
        ),
        const SizedBox(height: CajuiSpacing.lg),
        const CaptureDateSection(yesterday: true),
        const SizedBox(height: CajuiSpacing.lg),
        _choices(),
      ],
    );
  }

  /// Em que moeda entrou, e se é a renda do mês. Tocar no salário de novo
  /// desmarca: vira dinheiro extra do mês.
  Widget _choices() => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final (label, selected) in [
        ('Na conta', true),
        ('No vale', false),
        ('Salário · $salary', true),
      ])
        CajuiChip(label: label, selected: selected, onSelected: (_) {}),
    ],
  );

  Widget _footer() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CajuiButton(label: 'Registrar entrada', expand: true, onPressed: () {}),
      const SizedBox(height: CajuiSpacing.sm),
      CajuiButton(
        label: 'É uma despesa',
        variant: CajuiButtonVariant.secondary,
        expand: true,
        onPressed: () {},
      ),
      CajuiButton(
        label: 'Descartar',
        variant: CajuiButtonVariant.ghost,
        expand: true,
        onPressed: () {},
      ),
    ],
  );
}
