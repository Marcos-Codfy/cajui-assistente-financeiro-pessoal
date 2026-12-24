import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/application/bank_logos.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A linha do cartão: o que há a pagar, a próxima fatura e o uso do mês.
/// Tocar abre a fatura.
class CardRow extends ConsumerWidget {
  /// Cria a linha de [line].
  const new(this.line, {super.key});

  /// O cartão.
  final CardLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skin = CajuiCardSkin.of(line.card.skin);
    return CajuiListRow(
      leading: skin.isBank
          ? CajuiBankMark(
              skin: skin,
              logo: ref.watch(bankLogoProvider(skin)).value,
            )
          : const CajuiIcon(CajuiIconData.card),
      title: line.card.name,
      subtitle: '${line.statementText}\n${line.usageText}',
      trailing: const CajuiIcon(CajuiIconData.chevronRight),
      semanticLabel: '${line.card.name}, ver a fatura',
      onPressed: () => context
          .coordinator(cardsCoordinatorProvider)
          .openStatement(line.card),
    );
  }
}
