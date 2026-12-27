import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/application/money_now_provider.dart';
import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
import 'package:cajui/src/features/money/presentation/money_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As contas em aberto dentro da conversa, com o "Paguei" em cada uma
/// (RN-1201). Os números são os do livro de agora: pagar aqui muda o total na
/// hora, e a conta paga fica no lugar, com o Desfazer.
class BillsPieceView extends ConsumerStatefulWidget {
  /// Cria a lista.
  const new({super.key});

  @override
  ConsumerState<BillsPieceView> createState() => _BillsPieceViewState();
}

class _BillsPieceViewState extends ConsumerState<BillsPieceView> {
  /// Mais que isto vira rolagem dentro da conversa: o resto fica a um toque,
  /// em Meu dinheiro.
  static const _most = 6;

  /// As contas de quando a lista apareceu, na ordem: a que é paga não sai do
  /// lugar debaixo do dedo.
  List<String>? _shown;

  @override
  Widget build(BuildContext context) {
    final money = ref.watch(moneyNowProvider);
    if (money == null) return const CajuiSkeleton(height: 148);
    final shown = _shown ??= [
      for (final item in money.open.take(_most)) item.key,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    final byKey = {for (final item in money.obligations) item.key: item};
    final items = [for (final key in shown) ?byKey[key]];
    final hidden = money.open.where((each) => !shown.contains(each.key));
    return CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _total(money),
          const SizedBox(height: CajuiSpacing.sm),
          for (final (index, item) in items.indexed)
            CajuiEntrance(
              key: ValueKey(item.key),
              index: index,
              child: BillTile(item),
            ),
          if (hidden.isNotEmpty) _more(context, hidden.length),
        ],
      ),
    );
  }

  Widget _total(MoneyNow money) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          money.toPay.isPositive ? 'Falta pagar' : 'Tudo pago neste mês',
          style: theme.typography.label.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
        CajuiRollingAmount(money.toPay.cents, large: true),
        Text(
          BalanceWords.toPayCaption(money),
          style: theme.typography.caption.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
      ],
    );
  }

  Widget _more(BuildContext context, int count) => CajuiButton(
    label: count == 1 ? 'Ver mais 1 conta' : 'Ver mais $count contas',
    variant: CajuiButtonVariant.ghost,
    onPressed: () =>
        unawaited(context.coordinator(moneyCoordinatorProvider).openMoney()),
  );
}
