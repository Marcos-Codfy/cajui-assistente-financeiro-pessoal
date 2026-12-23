import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:cajui/src/features/coach/presentation/next_step_notice.dart';
import 'package:cajui/src/features/coach/presentation/report/report_state.dart';
import 'package:cajui/src/features/coach/presentation/report/report_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O relatório da semana ou do mês (RN-1152): quanto se gastou, o que mudou
/// em relação ao período anterior e a próxima atitude.
class ReportPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  static const _gap = SizedBox(height: CajuiSpacing.lg);
  static const _largestCount = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CajuiScreen(
    title: 'Relatório',
    onBack: context.back,
    children: switch (ref.watch(reportViewModelProvider)) {
      ReportLoading() => const [CajuiSkeleton(height: 148)],
      final ReportReady ready => _ready(
        context,
        ready,
        ref.read(reportViewModelProvider.notifier),
      ),
    },
  );

  static List<Widget> _ready(
    BuildContext context,
    ReportReady state,
    ReportViewModel model,
  ) {
    final report = state.report;
    return [
      _periods(state, model),
      _gap,
      _spent(state),
      _gap,
      ?NextStepNotice.of(context, state.step),
      const CajuiSectionTitle('Na conta'),
      _amount('Entrou', report.cameIn),
      _amount('Saiu', report.wentOut),
      if (report.spent.mealVoucher.isPositive)
        _amount('No vale', report.spent.mealVoucher, CajuiAmountTone.accent),
      if (report.silentDays > 0)
        _text(context, CoachWords.silent(report.silentDays)),
      ..._categories(report),
      ..._largest(report),
    ];
  }

  static Widget _periods(ReportReady state, ReportViewModel model) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      CajuiChip(
        label: 'Últimos 7 dias',
        selected: !state.isMonth,
        onSelected: (_) => model.show(month: false),
      ),
      CajuiChip(
        label: 'Este mês',
        selected: state.isMonth,
        onSelected: (_) => model.show(month: true),
      ),
    ],
  );

  static Widget _spent(ReportReady state) {
    final report = state.report;
    final versus = CoachWords.versus(
      report.spent.cash,
      report.spentBefore.cash,
      isMonth: state.isMonth,
    );
    final pace = state.pace;
    return CajuiStatCard(
      label: 'Gastei, com o cartão',
      cents: report.spent.cash.cents,
      large: true,
      caption: pace == null ? versus : '$versus ${CoachWords.pace(pace)}',
    );
  }

  static List<Widget> _categories(PeriodReport report) => [
    if (report.categories.isNotEmpty) const CajuiSectionTitle('Onde gastei'),
    for (final change in report.categories)
      CajuiListRow(
        title: change.name,
        subtitle: CoachWords.change(change),
        trailing: CajuiAmountText(change.amount.cents),
      ),
  ];

  static List<Widget> _largest(PeriodReport report) => [
    if (report.entries.isNotEmpty) const CajuiSectionTitle('Os maiores'),
    for (final entry in report.entries.take(_largestCount))
      CajuiListRow(
        title: entry.description,
        subtitle: DateLabels.dayMonth(entry.occurredOn),
        trailing: CajuiAmountText(entry.amount.cents),
      ),
  ];

  static Widget _amount(
    String title,
    Money amount, [
    CajuiAmountTone tone = CajuiAmountTone.neutral,
  ]) => CajuiListRow(
    title: title,
    trailing: CajuiAmountText(amount.cents, tone: tone),
  );

  static Widget _text(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Text(
      text,
      style: theme.typography.caption.copyWith(color: theme.colors.text.muted),
    );
  }
}
