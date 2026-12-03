import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_state.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_view_model.dart';
import 'package:cajui/src/features/debts/presentation/debts/widgets/debt_row.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As dívidas de verdade, como na planilha: só o que atravessa mais de um
/// mês, na ordem em que vão ser quitadas — "uma de cada vez".
///
/// O total nunca é o número em destaque (RN-540): fica no pé, somando as
/// dívidas e as parcelas de cartão que ainda vão vencer.
class DebtsPage extends ConsumerWidget {
  /// Cria a tela de dívidas.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(debtsViewModelProvider);
    return CajuiScreen(
      title: 'Minhas dívidas',
      overline: 'Só o que você paga em mais de um mês',
      onBack: context.back,
      // A rolagem em profundidade e a entrada de câmera (ADR-028).
      depth: true,
      cinematic: true,
      footer: state.canRegister ? _register(context) : null,
      children: [
        ...switch (state) {
          DebtsEmpty() => const [_noDebtsYet],
          DebtsListed(:final open) => [
            for (final line in open) _row(context, line),
          ],
        },
        if (state.owed case final owed?) _Owed(owed),
        if (state case DebtsListed(:final paidOff) when paidOff.isNotEmpty) ...[
          const CajuiSectionTitle('Quitadas'),
          for (final line in paidOff) _row(context, line),
        ],
      ],
    );
  }

  /// A consulta pela web não grava: sem o botão que giraria para sempre.
  static Widget _register(BuildContext context) => CajuiButton(
    label: 'Cadastrar dívida',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: () =>
        context.coordinator(debtsCoordinatorProvider).openDebtForm(),
  );

  /// O ipê em flor: não ter dívida é o vazio que é boa notícia.
  static const _noDebtsYet = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.ipe),
    title: 'Nenhuma dívida cadastrada',
    message:
        'Dívida é só o que você paga em mais de um mês: parcelamento, carnê, '
        'conta atrasada ou rotativo do cartão. Compra no cartão paga inteira '
        'na fatura seguinte é gasto do mês.',
  );

  static Widget _row(BuildContext context, DebtLine line) => DebtRow(
    debt: line.debt,
    owed: line.owed,
    position: line.position,
    onPressed: () =>
        context.coordinator(debtsCoordinatorProvider).openDebt(line.debt.id),
  );
}

/// Quanto ainda devo, somando as dívidas e as parcelas de cartão que ainda
/// vão vencer (RN-1032). Fica no pé da lista, e não em destaque.
class _Owed extends StatelessWidget {
  const new(this.total);

  final Money total;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.md),
      child: Text(
        'Quanto ainda devo, com as parcelas de cartão: '
        '${BrlFormatter.format(total.cents)}',
        style: theme.typography.label.copyWith(color: theme.colors.text.muted),
      ),
    );
  }
}
