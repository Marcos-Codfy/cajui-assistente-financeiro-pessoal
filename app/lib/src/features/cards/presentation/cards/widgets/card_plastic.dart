import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/application/bank_logos.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O cartão desenhado, com a marca do banco e o uso do limite no verso. Sem
/// limite informado, o convite para informar.
class CardPlastic extends ConsumerWidget {
  /// Cria o plástico de [line]; [tilt] é a inclinação do celular.
  const new(this.line, {this.tilt, super.key});

  /// O cartão.
  final CardLine line;

  /// A inclinação do celular; nula com a tela parada.
  final CajuiTilt? tilt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = line.card;
    final usage = line.usage;
    if (!line.hasLimit || usage == null) {
      return CajuiButton(
        label: 'Informe o limite do cartão',
        icon: CajuiIconData.card,
        variant: CajuiButtonVariant.ghost,
        onPressed: () => context
            .coordinator(cardsCoordinatorProvider)
            .openCardForm(card: card),
      );
    }
    final skin = CajuiCardSkin.of(card.skin);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: CajuiCreditCard3D(
        name: card.name,
        detail: 'fecha dia ${card.closingDay} · vence dia ${card.dueDay}',
        usedCents: usage.used.cents,
        limitCents: usage.limit.cents,
        tilt: tilt,
        skin: skin,
        logo: ref.watch(bankLogoProvider(skin)).value,
      ),
    );
  }
}
