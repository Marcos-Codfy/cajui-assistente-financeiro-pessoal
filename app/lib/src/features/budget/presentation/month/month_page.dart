import 'dart:async';

import 'package:cajui/src/core/appearance/block_badge.dart';
import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/budget/presentation/month/month_view_model.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_ring.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/month_timeline.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Meu mês": o que entrou, o que saiu, para onde foi e como cada categoria
/// está em relação ao previsto.
///
/// Só mostra o que aconteceu. O previsto aparece ao lado do gasto, com o
/// nome dele, e nunca somado (RN-1138). Nada aqui é conta da tela.
class MonthPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final back = context.back;
    return switch (ref.watch(monthViewModelProvider)) {
      MonthLoading() => CajuiScreen(
        title: 'Meu mês',
        onBack: back,
        children: const [CajuiSkeleton(height: 240)],
      ),
      final MonthReady ready => CajuiScreen(
        title: 'Meu mês',
        overline: DateLabels.month(ready.budget.month),
        onBack: back,
        // A rolagem em profundidade, sem a entrada de câmera: aqui quem
        // chega é o número que voa do Início, e a pose de chegada deformava
        // o destino do voo — ele pousava 14% menor e dava um salto
        // (ADR-028).
        depth: true,
        footer: _export(ref),
        children: [
          _headline(ready.record),
          ..._where(ready),
          ..._comesIn(ready),
          ..._goesOut(ready.budget, ready.categories),
        ],
      ),
    };
  }

  /// Para onde foi — o anel; sem nada saindo, não há o que mostrar — e os
  /// vencimentos do mês.
  static List<Widget> _where(MonthReady ready) => [
    if (ready.budget.totalSpent.isPositive)
      MonthRing(budget: ready.budget, categories: ready.categories),
    MonthTimeline(bills: ready.bills, today: ready.today),
  ];

  /// Levar o mês para planilha (RN-1090): a garantia de que os números
  /// nunca ficam presos no app — o dono veio de uma planilha.
  static Widget _export(WidgetRef ref) => CajuiButton(
    label: 'Levar para planilha',
    icon: CajuiIconData.share,
    variant: CajuiButtonVariant.secondary,
    expand: true,
    onPressed: () =>
        unawaited(ref.read(monthViewModelProvider.notifier).export()),
  );

  /// A diferença entre o que entrou e o que saiu.
  static Widget _headline(MonthRecord record) {
    final spentMore = record.leftOver.isNegative;
    return CajuiStatCard(
      label: spentMore ? 'Saiu a mais do que entrou' : 'Entrou a mais',
      cents: (spentMore ? -record.leftOver : record.leftOver).cents,
      tone: spentMore ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      large: true,
      caption:
          'Entrou ${_brl(record.cameIn)} e saiu ${_brl(record.wentOut)} em '
          'dinheiro',
    );
  }

  static String _brl(Money amount) => BrlFormatter.format(amount.cents);

  static Widget _row(
    String title,
    Money amount, {
    String? subtitle,
    Block? block,
  }) => CajuiListRow(
    leading: block == null ? null : BlockBadge(block),
    title: title,
    subtitle: subtitle,
    trailing: CajuiAmountText(amount.cents),
  );

  static List<Widget> _comesIn(MonthReady ready) => [
    const CajuiSectionTitle('Renda do mês'),
    _row('Já recebido', ready.record.cameIn),
    _row(
      'Previsto no mês',
      ready.budget.cashIncome,
      subtitle: ready.cashSubtitle,
    ),
    _row(
      'Vale alimentação',
      ready.budget.voucher,
      subtitle: 'Não é dinheiro: só compra comida',
    ),
  ];

  static List<Widget> _goesOut(
    MonthBudget budget,
    Map<String, Category> categories,
  ) => [
    const CajuiSectionTitle('Gasto e previsto'),
    ..._group('Contas fixas', Block.fixed, budget, categories),
    ..._group('Assinaturas', Block.subscription, budget, categories),
    ..._group('Gastos do dia a dia', Block.variable, budget, categories),
    ..._group('Dívidas', Block.debt, budget, categories),
    if (budget.tithe.isPositive)
      _row('Dízimo', budget.tithe, subtitle: 'previsto sobre a renda do mês'),
  ];

  /// O gasto do grupo e, embaixo, cada categoria: o valor à direita é
  /// sempre o que foi gasto; o previsto vem em palavras.
  static List<Widget> _group(
    String title,
    Block block,
    MonthBudget budget,
    Map<String, Category> categories,
  ) => [
    _row(
      title,
      budget.spentOf(block),
      subtitle: 'previsto ${_brl(budget.plannedOf(block))}',
      block: block,
    ),
    for (final item in budget.itemsOf(block))
      Padding(
        // Recuada, e sem caixa à esquerda: a categoria é parte do grupo de
        // cima, e não um item com ícone próprio.
        padding: const EdgeInsets.only(left: CajuiSpacing.lg),
        child: CajuiListRow(
          title: categories[item.categoryId]?.name ?? 'Outra',
          subtitle: _against(item),
          trailing: CajuiAmountText(item.spent.cents),
        ),
      ),
  ];

  static String _against(BudgetItem item) {
    if (!item.planned.isPositive) return 'sem previsto';
    final over = item.spent - item.planned;
    final planned = 'previsto ${_brl(item.planned)}';
    return over.isPositive
        ? '$planned · passou ${_brl(over)}'
        : '$planned · ainda cabe ${_brl(item.leftInPlan)}';
  }
}
