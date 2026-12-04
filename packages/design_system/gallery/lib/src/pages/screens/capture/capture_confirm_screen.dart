import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_fields.dart';
import 'package:gallery/src/pages/screens/capture/capture_header.dart';
import 'package:gallery/src/pages/screens/capture/capture_sample.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// "Conferir comprovante": o formulário de lançar, já preenchido com o que a
/// leitura resolveu, com o cabeçalho da captura acima dos campos.
class CaptureConfirmScreen extends StatelessWidget {
  /// Cria a conferência de [sample].
  const new(this.sample, {super.key});

  /// O comprovante lido.
  final CaptureSample sample;

  @override
  Widget build(BuildContext context) {
    return MockScreen(
      back: true,
      title: 'Conferir comprovante',
      footer: _footer(),
      children: [
        CaptureHeader(sample),
        const SizedBox(height: CajuiSpacing.lg),
        CaptureFields(sample),
      ],
    );
  }

  /// "Lançar" diz o que falta quando falta: botão apagado sem motivo deixa
  /// a pessoa procurando o erro. "Conferir depois" guarda; "Descartar" só
  /// apaga a cópia guardada no app.
  Widget _footer() {
    final ready = sample.cents > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiButton(
          label: sample.submitLabel,
          expand: true,
          onPressed: ready ? () {} : null,
        ),
        for (final (label, variant) in const [
          ('Conferir depois', CajuiButtonVariant.secondary),
          ('Descartar', CajuiButtonVariant.ghost),
        ]) ...[
          const SizedBox(height: CajuiSpacing.sm),
          CajuiButton(
            label: label,
            variant: variant,
            expand: true,
            onPressed: () {},
          ),
        ],
      ],
    );
  }
}
