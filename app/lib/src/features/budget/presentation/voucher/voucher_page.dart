import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/voucher/voucher_state.dart';
import 'package:cajui/src/features/budget/presentation/voucher/voucher_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O vale: o saldo que o Cajui calcula e a conferência com o app da
/// operadora (RN-123, BL-079).
///
/// O vale é outra moeda e nunca se soma ao dinheiro (RN-111). As frases e a
/// conta do acerto vêm prontas do ViewModel; a tela só desenha.
class VoucherPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final back = context.back;
    return switch (ref.watch(voucherViewModelProvider)) {
      VoucherLoading() => CajuiScreen(
        title: 'Vale',
        onBack: back,
        children: const [CajuiSkeleton(height: 200)],
      ),
      final VoucherReady ready => CajuiScreen(
        title: 'Vale',
        overline: DateLabels.month(ready.month),
        onBack: back,
        // A rolagem em profundidade e a entrada de câmera (ADR-028).
        depth: true,
        cinematic: true,
        footer: ready.canCheck ? _footer(ref, ready) : null,
        children: [
          ..._numbers(ready),
          if (ready.canCheck) ..._check(context, ref, ready),
          ..._adjustments(ready.adjustments),
        ],
      ),
    };
  }

  static List<Widget> _numbers(VoucherReady ready) => [
    CajuiStatCard(
      label: 'Saldo do vale',
      cents: ready.balance.cents,
      large: true,
      tone: CajuiAmountTone.accent,
      caption: ready.balanceCaption,
    ),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiStatCard(
      label: 'Vale alimentação do mês',
      cents: ready.monthVoucher.cents,
      caption: ready.coveredCaption,
      sunken: true,
    ),
  ];

  /// A conferência: o número da operadora, e o aviso de que deu certo. O
  /// campo parte do saldo do Cajui, e a chave o mantém o mesmo quando o
  /// aviso aparece acima dele — recriado, ele voltava a zero e mostrava um
  /// número diferente do que o botão acertaria.
  static List<Widget> _check(
    BuildContext context,
    WidgetRef ref,
    VoucherReady ready,
  ) {
    final settled = ready.settled;
    final viewModel = ref.read(voucherViewModelProvider.notifier);
    final theme = CajuiTheme.of(context);
    return [
      const CajuiSectionTitle('Conferir com a operadora'),
      Text(
        'Se o app da operadora mostra outro saldo, digite aqui. O Cajui '
        'acerta a diferença, que não conta como gasto nem como renda.',
        style: theme.typography.body.copyWith(color: theme.colors.text.muted),
      ),
      const SizedBox(height: CajuiSpacing.lg),
      if (settled != null) ..._settledNotice(settled, viewModel),
      CajuiAmountField(
        key: const ValueKey('saldo-da-operadora'),
        label: 'O app da operadora diz',
        initialCents: ready.balance.cents,
        onChanged: viewModel.type,
      ),
    ];
  }

  /// O aviso de que o saldo foi acertado para [settled], até ser dispensado.
  static List<Widget> _settledNotice(
    Money settled,
    VoucherViewModel viewModel,
  ) => [
    CajuiNotice(
      what: 'Saldo acertado para ${BrlFormatter.format(settled.cents)}.',
      intent: CajuiNoticeIntent.positive,
      onDismiss: viewModel.dismissSettled,
    ),
    const SizedBox(height: CajuiSpacing.lg),
  ];

  /// Liga quando o número do campo dá um acerto — inclusive para zerar,
  /// o caso mais comum no fim do mês (RN-123).
  static Widget _footer(WidgetRef ref, VoucherReady ready) => CajuiButton(
    label: 'Acertar o saldo',
    expand: true,
    loading: ready.saving,
    onPressed: ready.canSettle
        ? () => unawaited(ref.read(voucherViewModelProvider.notifier).settle())
        : null,
  );

  /// Os últimos acertos: quando, e de quanto, para a pessoa ver o que o
  /// Cajui fez com o número que ela deu.
  static List<Widget> _adjustments(List<VoucherAdjustment> recent) {
    if (recent.isEmpty) return const [];
    return [
      const CajuiSectionTitle('Acertos'),
      for (final adjustment in recent)
        CajuiListRow(
          title: DateLabels.short(adjustment.on),
          subtitle: adjustment.reason,
          trailing: CajuiAmountText(adjustment.amount.cents),
        ),
    ];
  }
}
