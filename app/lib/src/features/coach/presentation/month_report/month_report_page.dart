import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:cajui/src/features/coach/application/report_words.dart';
import 'package:cajui/src/features/coach/presentation/month_report/month_report_view_model.dart';
import 'package:cajui/src/features/coach/presentation/month_report/report_category_bars.dart';
import 'package:cajui/src/features/coach/presentation/month_report/report_share_row.dart';
import 'package:cajui/src/features/coach/presentation/month_report/report_week_chart.dart';
import 'package:cajui/src/features/coach/presentation/next_step_notice.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O relatório de um mês que a Juju montou (RN-1205): o resultado, a leitura
/// dela, os gráficos, o que chamou atenção e o que fazer. Os números são do
/// domínio; dela é só a leitura.
class MonthReportPage extends ConsumerWidget {
  /// Cria a tela do mês [month], com a leitura [reading], quando há.
  const new({required this.month, this.reading, super.key});

  /// O mês.
  final BudgetMonth month;

  /// O que a Juju escreveu sobre ele.
  final String? reading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(monthReportViewModelProvider(month));
    return CajuiScreen(
      title: report == null ? 'Relatório' : ReportWords.title(report),
      onBack: context.back,
      children: report == null
          ? const [CajuiSkeleton(height: 148)]
          : [
              for (final (index, part) in _parts(context, report).indexed)
                CajuiEntrance(index: index, child: part),
            ],
    );
  }

  List<Widget> _parts(BuildContext context, MonthReport report) => [
    _summary(report),
    const SizedBox(height: CajuiSpacing.lg),
    ReportShareRow(month: month, reading: reading),
    if (reading case final text?) ..._reading(context, text),
    ..._account(report.period),
    if (report.period.categories.isNotEmpty) ...[
      const CajuiSectionTitle('Para onde foi'),
      ReportCategoryBars(report.period.categories),
    ],
    if (report.heaviestWeek != null) ...[
      const CajuiSectionTitle('Semana a semana'),
      ReportWeekChart(report.weeks),
    ],
    ..._attention(context, report),
  ];

  static Widget _summary(MonthReport report) => CajuiStatCard(
    label: 'Gastei, com o cartão',
    cents: report.period.spent.cash.cents,
    large: true,
    caption: [
      ReportWords.versus(report),
      if (report.pace case final pace?) CoachWords.pace(pace),
    ].join(' '),
  );

  static List<Widget> _reading(BuildContext context, String text) => [
    const CajuiSectionTitle('A leitura da Juju'),
    CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Text(text, style: CajuiTheme.of(context).typography.body),
    ),
  ];

  static List<Widget> _account(PeriodReport period) => [
    const CajuiSectionTitle('Na conta'),
    _amount('Entrou', period.cameIn),
    _amount('Saiu', period.wentOut),
    if (period.spent.mealVoucher.isPositive)
      _amount('No vale', period.spent.mealVoucher, CajuiAmountTone.accent),
  ];

  static Widget _amount(
    String title,
    Money amount, [
    CajuiAmountTone tone = CajuiAmountTone.neutral,
  ]) => CajuiListRow(
    title: title,
    trailing: CajuiAmountText(amount.cents, tone: tone),
  );

  static List<Widget> _attention(BuildContext context, MonthReport report) {
    final notes = ReportWords.highlights(report);
    final step = report.step;
    final notice = step == null ? null : NextStepNotice.of(context, step);
    return [
      if (notes.isNotEmpty) const CajuiSectionTitle('O que chamou atenção'),
      for (final note in notes) _note(context, note),
      if (notice != null) ...[
        const CajuiSectionTitle('O que fazer agora'),
        notice,
      ],
    ];
  }

  static Widget _note(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.sm,
        children: [
          CajuiIcon(
            CajuiIconData.eye,
            size: 18,
            color: theme.colors.text.muted,
          ),
          Expanded(child: Text(text, style: theme.typography.body)),
        ],
      ),
    );
  }
}
