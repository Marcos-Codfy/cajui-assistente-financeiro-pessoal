import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_sample.dart';

/// O que a conferência mostra acima dos campos, na ordem do app: os avisos,
/// com que certeza a leitura veio, os valores e as categorias em dúvida a um
/// toque de trocar, e a porta para o que foi lido.
///
/// O campo já vem com o candidato mais provável; os chips são os **outros**,
/// para quem quiser trocar sem abrir a lista.
class CaptureHeader extends StatelessWidget {
  /// Cria o cabeçalho de [sample].
  const new(this.sample, {super.key});

  /// O comprovante lido.
  final CaptureSample sample;

  @override
  Widget build(BuildContext context) {
    final amounts = sample.amountCandidates;
    final others = sample.alternatives;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final notice in sample.warnings) ...[
          notice,
          const SizedBox(height: CajuiSpacing.lg),
        ],
        CajuiConfidenceIndicator(sample.confidence),
        if (amounts.length > 1) ...[
          const SizedBox(height: CajuiSpacing.md),
          _suggestion(context, 'Achei mais de um valor. Qual é o da compra?', [
            for (final cents in amounts) BrlFormatter.format(cents),
          ]),
        ],
        if (others.isNotEmpty) ...[
          const SizedBox(height: CajuiSpacing.md),
          _suggestion(context, 'Pode ser também:', others),
        ],
        const SizedBox(height: CajuiSpacing.sm),
        _seeWhatWasRead,
      ],
    );
  }

  /// A porta para a transparência do fluxo (RN-735).
  static final Widget _seeWhatWasRead = Align(
    alignment: Alignment.centerLeft,
    child: CajuiButton(
      label: 'Ver o que foi lido',
      variant: CajuiButtonVariant.ghost,
      size: CajuiButtonSize.compact,
      onPressed: () {},
    ),
  );

  /// Uma pergunta com as respostas em chips.
  Widget _suggestion(
    BuildContext context,
    String question,
    List<String> labels,
  ) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: theme.typography.label.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
        const SizedBox(height: CajuiSpacing.sm),
        Wrap(
          spacing: CajuiSpacing.sm,
          runSpacing: CajuiSpacing.sm,
          children: [
            for (final label in labels)
              CajuiChip(label: label, selected: false, onSelected: (_) {}),
          ],
        ),
      ],
    );
  }
}
