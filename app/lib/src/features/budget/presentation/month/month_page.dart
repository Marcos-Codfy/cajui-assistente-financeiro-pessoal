import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/budget/presentation/month/month_view_model.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_plan_section.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_spending.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_statement.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_timeline.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Meu mês", em duas partes: para onde foi o dinheiro e a conta.
///
/// Só mostra o que aconteceu. Nada aqui é conta da tela.
class MonthPage extends ConsumerStatefulWidget {
  /// Cria a tela. Com [startsOnStatement], abre direto na conta.
  const new({this.startsOnStatement = false, super.key});

  /// Se a primeira parte à vista é a conta.
  final bool startsOnStatement;

  @override
  ConsumerState<MonthPage> createState() => _MonthPageState();
}

class _MonthPageState extends ConsumerState<MonthPage> {
  late bool _statement = widget.startsOnStatement;

  @override
  Widget build(BuildContext context) =>
      switch (ref.watch(monthViewModelProvider)) {
        MonthLoading() => CajuiScreen(
          title: 'Meu mês',
          onBack: context.back,
          children: const [CajuiSkeleton(height: 240)],
        ),
        final MonthReady ready => CajuiScreen(
          title: 'Meu mês',
          overline: DateLabels.month(ready.budget.month),
          onBack: context.back,
          // A rolagem em profundidade, sem a entrada de câmera: aqui quem
          // chega é o número que voa do Início, e a pose de chegada deformava
          // o destino do voo — ele pousava 14% menor e dava um salto
          // (ADR-028).
          depth: true,
          footer: _export(),
          children: [
            _parts(),
            const SizedBox(height: CajuiSpacing.lg),
            if (_statement) ..._account(ready) else MonthSpending(month: ready),
          ],
        ),
      };

  Widget _parts() => CajuiChipRow<bool>(
    semanticLabel: 'Parte do mês',
    options: const [
      (id: false, label: 'Para onde foi'),
      (id: true, label: 'A conta'),
    ],
    selected: _statement,
    onSelected: (value) => setState(() => _statement = value),
  );

  static List<Widget> _account(MonthReady ready) => [
    MonthStatement(month: ready),
    MonthTimeline(bills: ready.bills, today: ready.money.today),
    MonthPlanSection(month: ready),
  ];

  /// Levar o mês para planilha (RN-1090): a garantia de que os números
  /// nunca ficam presos no app — o dono veio de uma planilha.
  Widget _export() => CajuiButton(
    label: 'Levar para planilha',
    icon: CajuiIconData.share,
    variant: CajuiButtonVariant.secondary,
    expand: true,
    onPressed: () =>
        unawaited(ref.read(monthViewModelProvider.notifier).export()),
  );
}
