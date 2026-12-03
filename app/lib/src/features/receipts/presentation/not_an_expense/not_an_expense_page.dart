import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/presentation/not_an_expense/not_an_expense_state.dart';
import 'package:cajui/src/features/receipts/presentation/not_an_expense/not_an_expense_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um comprovante que **não é despesa**: pagamento de fatura de cartão ou
/// transferência entre contas da própria pessoa (RN-756, RN-759).
///
/// Lançar um deles contaria o mesmo dinheiro duas vezes. A tela diz isso e,
/// na fatura, leva à tela do cartão: é lá que o domínio mostra **qual**
/// fatura está aberta e quanto falta — o mês do pagamento nem sempre é o da
/// fatura. Quando só a IA achou que não era compra, a tela pergunta, e "É
/// uma despesa" fica à mão (RN-757).
class NotAnExpensePage extends ConsumerWidget {
  /// Cria a tela de [capture].
  const new({required this.capture, super.key});

  /// O comprovante lido.
  final Capture capture;

  /// O ViewModel é lido na hora do toque, e não guardado: ele é refeito
  /// quando o livro muda, e o de antes já não responde.
  NotAnExpenseViewModel _of(WidgetRef ref) =>
      ref.read(notAnExpenseViewModelProvider(capture).notifier);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(notAnExpenseViewModelProvider(capture))) {
      NotAnExpenseReady() && final state => CajuiScreen(
        title: _title(state),
        onBack: () => _of(ref).defer(),
        footer: _footer(context, ref, state),
        children: [
          _text(context, state),
          if (state.cardChoices.isNotEmpty) ...[
            const SizedBox(height: CajuiSpacing.lg),
            _whichCard(ref, state),
          ],
        ],
      ),
    };
  }

  static String _title(NotAnExpenseReady state) {
    final title = state.isCardPayment
        ? 'Pagamento de fatura'
        : 'Entre contas suas';
    return state.inDoubt ? '$title?' : title;
  }

  static Widget _text(BuildContext context, NotAnExpenseReady state) {
    final theme = CajuiTheme.of(context);
    final doubt = state.inDoubt ? 'Li isto assim, mas não tenho certeza. ' : '';
    final why = state.isCardPayment
        ? 'Pagamento de fatura não é despesa: as compras do cartão já '
              'contaram quando foram feitas. Lançar de novo contaria o mesmo '
              'dinheiro duas vezes.'
        : 'Dinheiro que vai de uma conta sua para outra não é gasto nem '
              'renda. Não precisa lançar.';
    return Text(
      '$doubt${state.readSummary}$why',
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }

  Widget _whichCard(WidgetRef ref, NotAnExpenseReady state) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final card in state.cardChoices)
        CajuiChip(
          label: card.name,
          selected: state.card?.id == card.id,
          onSelected: (_) => _of(ref).chooseCard(card),
        ),
    ],
  );

  /// A fatura abre pelo coordinator dos cartões; na volta, a saída
  /// principal vira "Pronto".
  Future<void> _openStatement(
    BuildContext context,
    WidgetRef ref,
    CreditCard card,
  ) async {
    await context.coordinator(cardsCoordinatorProvider).openStatement(card);
    if (context.mounted) _of(ref).statementVisited();
  }

  Widget _footer(BuildContext context, WidgetRef ref, NotAnExpenseReady state) {
    final card = state.card;
    final canOpen = state.canOpenStatement && card != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canOpen)
          _primary(
            'Ver a fatura e registrar o pagamento',
            () => _openStatement(context, ref, card),
          ),
        if (state.visited) _primary('Pronto', () => _of(ref).done()),
        CajuiButton(
          label: 'Não lançar',
          variant: canOpen || state.visited
              ? CajuiButtonVariant.secondary
              : CajuiButtonVariant.primary,
          expand: true,
          onPressed: () => _of(ref).discard(),
        ),
        _asExpense(ref, inDoubt: state.inDoubt),
      ],
    );
  }

  /// "É uma despesa": discreto quando a leitura teve certeza, à mão quando
  /// não teve.
  Widget _asExpense(WidgetRef ref, {required bool inDoubt}) => CajuiButton(
    label: 'É uma despesa',
    variant: inDoubt ? CajuiButtonVariant.secondary : CajuiButtonVariant.ghost,
    expand: true,
    onPressed: () => _of(ref).treatAsExpense(),
  );

  static Widget _primary(String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
    child: CajuiButton(label: label, expand: true, onPressed: onPressed),
  );
}
