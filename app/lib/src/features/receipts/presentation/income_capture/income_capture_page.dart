import 'package:cajui/src/features/budget/presentation/shared/income_twin_notice.dart';
import 'package:cajui/src/features/ledger/presentation/shared/date_section.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/presentation/income_capture/income_capture_state.dart';
import 'package:cajui/src/features/receipts/presentation/income_capture/income_capture_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um comprovante de dinheiro que **entrou**: Pix recebido, transferência
/// para a pessoa. Vira recebimento, nunca despesa (RN-758).
///
/// Vem preenchido com o que foi lido, e já diz se parece a renda do mês: o
/// salário que entra como avulso conta por cima do esperado, e a renda do
/// mês dobra. Se a leitura errou e era uma compra, "É uma despesa" leva à
/// conferência de sempre.
class IncomeCapturePage extends ConsumerWidget {
  /// Cria a tela de [capture].
  const new({required this.capture, super.key});

  /// O comprovante lido.
  final Capture capture;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(incomeCaptureViewModelProvider(capture));
    // Lido na hora do toque: o ViewModel é refeito quando o dia vira, e o
    // de antes já não responde.
    IncomeCaptureViewModel viewModel() =>
        ref.read(incomeCaptureViewModelProvider(capture).notifier);
    final saving = switch (state) {
      IncomeCaptureEditing() => false,
      IncomeCaptureSaving() => true,
    };
    return CajuiScreen(
      title: state.inDoubt ? 'Dinheiro que entrou?' : 'Dinheiro que entrou',
      onBack: saving ? null : () => viewModel().defer(),
      footer: _footer(context, state, viewModel, saving: saving),
      children: _fields(context, state, viewModel),
    );
  }

  List<Widget> _fields(
    BuildContext context,
    IncomeCaptureState state,
    IncomeCaptureViewModel Function() viewModel,
  ) {
    final theme = CajuiTheme.of(context);
    return [
      Text(
        _intro(inDoubt: state.inDoubt),
        style: theme.typography.body.copyWith(color: theme.colors.text.muted),
      ),
      const SizedBox(height: CajuiSpacing.xl),
      ..._repeated(state.twin),
      CajuiAmountField(
        label: 'Valor',
        initialCents: state.form.cents,
        onChanged: (cents) => viewModel().setAmount(cents),
      ),
      const SizedBox(height: CajuiSpacing.lg),
      DateSection(
        selected: state.form.on,
        today: state.today,
        onChanged: (day) => viewModel().setDate(day),
      ),
      const SizedBox(height: CajuiSpacing.lg),
      _choices(state, viewModel),
    ];
  }

  static List<Widget> _repeated(IncomeReceipt? twin) => [
    if (twin != null) ...[
      IncomeTwinNotice(twin),
      const SizedBox(height: CajuiSpacing.lg),
    ],
  ];

  static String _intro({required bool inDoubt}) => inDoubt
      ? 'Parece um comprovante de dinheiro recebido, mas não tenho certeza. '
            'Se for, ele entra na renda do mês, e não nos gastos.'
      : 'Li um comprovante de dinheiro recebido. Ele entra na renda do mês, '
            'e não nos gastos.';

  /// Em que moeda entrou, e se é a renda do mês ou uma entrada avulsa.
  Widget _choices(
    IncomeCaptureState state,
    IncomeCaptureViewModel Function() viewModel,
  ) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final (tender, label) in const [
        (Tender.cash, 'Na conta'),
        (Tender.mealVoucher, 'No vale'),
      ])
        CajuiChip(
          label: label,
          selected: state.form.tender == tender,
          onSelected: (_) => viewModel().setTender(tender),
        ),
      for (final salary in state.salaryChoices)
        CajuiChip(
          label: 'Salário · ${salary.name}',
          selected: state.form.salaryId == salary.id,
          onSelected: (_) => viewModel().toggleSalary(salary.id),
        ),
    ],
  );

  Widget _footer(
    BuildContext context,
    IncomeCaptureState state,
    IncomeCaptureViewModel Function() viewModel, {
    required bool saving,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CajuiButton(
        label: 'Registrar entrada',
        expand: true,
        loading: saving,
        onPressed: state.canRecord ? () => _record(context, viewModel()) : null,
      ),
      const SizedBox(height: CajuiSpacing.sm),
      CajuiButton(
        label: 'É uma despesa',
        variant: CajuiButtonVariant.secondary,
        expand: true,
        onPressed: saving ? null : () => viewModel().treatAsExpense(),
      ),
      CajuiButton(
        label: 'Descartar',
        variant: CajuiButtonVariant.ghost,
        expand: true,
        onPressed: saving ? null : () => viewModel().discard(),
      ),
    ],
  );

  /// O retorno de "guardado" é lido antes de gravar: a tela sai quando a
  /// fila anda.
  static Future<void> _record(
    BuildContext context,
    IncomeCaptureViewModel viewModel,
  ) {
    final feedback = CajuiFeedbackScope.of(context);
    return viewModel.record(onRecorded: feedback.saved);
  }
}
