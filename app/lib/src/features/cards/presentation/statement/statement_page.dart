import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_view_model.dart';
import 'package:cajui/src/features/cards/presentation/statement/widgets/statement_section.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A fatura de um cartão: uma **visão** das compras feitas nele, e nunca uma
/// despesa (RN-330).
///
/// Mostra a fatura que já fechou e a que está aberta. Pagar a fatura é uma
/// liquidação: as compras já contaram quando foram feitas, então o pagamento
/// não acrescenta nada às despesas do mês (RN-340).
class StatementPage extends ConsumerWidget {
  /// Cria a tela da fatura de [card].
  const new({required this.card, super.key});

  /// O cartão.
  final CreditCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = statementViewModelProvider(card);
    return switch (ref.watch(provider)) {
      StatementLoading(:final title) => LoadingPage(title: title),
      final StatementReady state => CajuiScreen(
        title: state.card.name,
        overline:
            'fecha dia ${state.card.closingDay} · '
            'vence dia ${state.card.dueDay}',
        onBack: context.back,
        children: [
          if (state.limit case final limit?) ...[
            _limitCard(limit),
            const SizedBox(height: CajuiSpacing.lg),
          ],
          if (state.nothingYet) _noPurchasesYet,
          for (final part in state.parts)
            StatementSection(
              view: part.view,
              book: state.book,
              title: part.title,
              onSettle: (amount) =>
                  ref.read(provider.notifier).settle(part.view, amount),
            ),
          ..._edit(context, state.card),
        ],
      ),
    };
  }

  /// O caminho para alterar o cartão — o limite muda com o banco.
  static List<Widget> _edit(BuildContext context, CreditCard card) => [
    const SizedBox(height: CajuiSpacing.lg),
    CajuiButton(
      label: 'Alterar cartão',
      variant: CajuiButtonVariant.ghost,
      onPressed: () => context
          .coordinator(cardsCoordinatorProvider)
          .openCardForm(card: card),
    ),
  ];

  /// O limite livre, com o medidor do que está tomado (RN-305). Passar do
  /// limite não vira alarme: o medidor enche, e a frase diz quanto passou.
  static Widget _limitCard(CardLimitUsage usage) {
    final limit = BrlFormatter.format(usage.limit.cents);
    final taken = BrlFormatter.format(usage.taken.cents);
    final over = BrlFormatter.format(usage.exceeded.cents);
    return CajuiStatCard(
      label: 'Limite livre',
      cents: usage.available.cents,
      meter: usage.fraction,
      caption: usage.exceeded.isPositive
          ? 'O tomado passou $over do limite de $limit. Conta as faturas '
                'em aberto e as parcelas por vencer.'
          : '$taken tomados de $limit: faturas em aberto e parcelas por '
                'vencer.',
    );
  }

  /// O cajuí: a fatura que ainda não começou.
  static const _noPurchasesYet = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.cashew),
    title: 'Nenhuma compra neste cartão',
    message:
        'Ao lançar uma despesa, escolha este cartão em "Por onde foi pago". '
        'A compra conta na categoria dela, no dia em que foi feita; a fatura '
        'aparece aqui, calculada.',
  );
}
