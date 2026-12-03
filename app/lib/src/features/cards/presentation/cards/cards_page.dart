import 'package:cajui/src/core/motion/tilt_providers.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_view_model.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os cartões de crédito cadastrados, e a porta para a fatura de cada um.
///
/// No Cajui o cartão é **por onde se paga**, nunca o que se gastou: a compra
/// conta na categoria dela, no dia em que foi feita, e a fatura é só uma
/// visão calculada das compras (RN-301, RN-330).
class CardsPage extends ConsumerWidget {
  /// Cria a tela de cartões.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cardsViewModelProvider);
    return CajuiScreen(
      title: 'Cartões de crédito',
      onBack: context.back,
      footer: state.canRegister ? _register(context) : null,
      depth: true,
      cinematic: true,
      children: switch (state) {
        CardsEmpty() => const [_noCardsYet],
        CardsWallet(:final lines) => [
          for (final line in lines)
            if (line.alert case final alert?) ...[
              CajuiNotice(
                intent: CajuiNoticeIntent.info,
                what: alert.what,
                meaning: alert.meaning,
              ),
              const SizedBox(height: CajuiSpacing.md),
            ],
          _wallet(context, lines, _tilt(context, ref)),
        ],
      },
    );
  }

  /// Os cartões numa carteira 3D (ADR-028): saem do maço ao abrir a tela,
  /// param no alto ao rolar e abrem em leque ao puxar além do topo. Cada um
  /// leva junto a sua linha de uso, para o número não se separar dele.
  Widget _wallet(
    BuildContext context,
    List<CardLine> lines,
    CajuiTilt? tilt,
  ) => CajuiWalletStack(
    // A chave guarda o leque aberto quando um aviso de limite aparece acima.
    key: const ValueKey('carteira'),
    children: [
      for (final line in lines)
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_plastic(context, line, tilt), _row(context, line)],
        ),
    ],
  );

  static Widget _register(BuildContext context) => CajuiButton(
    label: 'Cadastrar cartão',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: () =>
        context.coordinator(cardsCoordinatorProvider).openCardForm(),
  );

  /// Só à vista o sensor é lido: tela coberta por outra não balança.
  static CajuiTilt? _tilt(BuildContext context, WidgetRef ref) =>
      TickerMode.valuesOf(context).enabled
      ? ref.watch(deviceTiltProvider)
      : null;

  /// A folha: um cartão é o que ainda vai crescer na lista.
  static const _noCardsYet = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.leaf),
    title: 'Nenhum cartão ainda',
    message:
        'Cadastre o cartão para pagar compras com ele. O Cajui só precisa '
        'do nome e dos dias de fechamento e de vencimento — nunca do número.',
  );

  /// O cartão em 3D, que inclina com o celular e vira com um toque para
  /// mostrar o limite (escolha 2 do dono). Só com limite informado: sem ele
  /// não há o que mostrar no verso — e, no lugar, o convite para informar,
  /// senão ninguém descobre que o cartão existe (16/10/2026).
  static Widget _plastic(BuildContext context, CardLine line, CajuiTilt? tilt) {
    final card = line.card;
    final usage = line.usage;
    if (!line.hasLimit || usage == null) return _askLimit(context, card);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: CajuiCreditCard3D(
        name: card.name,
        detail: 'fecha dia ${card.closingDay} · vence dia ${card.dueDay}',
        usedCents: usage.used.cents,
        limitCents: usage.limit.cents,
        tilt: tilt,
        skin: CajuiCardSkin.of(card.skin),
      ),
    );
  }

  static Widget _askLimit(BuildContext context, CreditCard card) => CajuiButton(
    label: 'Informe o limite do cartão',
    icon: CajuiIconData.card,
    variant: CajuiButtonVariant.ghost,
    onPressed: () =>
        context.coordinator(cardsCoordinatorProvider).openCardForm(card: card),
  );

  Widget _row(BuildContext context, CardLine line) => CajuiListRow(
    leading: const CajuiIcon(CajuiIconData.card),
    title: line.card.name,
    subtitle: line.usageText,
    trailing: const CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: '${line.card.name}, ver a fatura',
    onPressed: () =>
        context.coordinator(cardsCoordinatorProvider).openStatement(line.card),
  );
}
