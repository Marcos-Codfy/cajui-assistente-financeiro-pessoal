import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/home/application/setup_steps.dart';
import 'package:cajui/src/features/settings/presentation/settings_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// "Primeiros passos": o que falta configurar, cada linha levando ao lugar.
/// Some quando não falta nada — não é aviso, é atalho — ou quando a pessoa
/// o dispensa: o que falta continua nos Ajustes (27/11/2026).
///
/// Recebe os passos e as ações do ViewModel do Início: aqui só se desenha e
/// se abre a tela de cada passo.
class HomeSetupCard extends StatelessWidget {
  /// Cria o cartão com os [steps] que faltam.
  const new({
    required this.steps,
    required this.onDismiss,
    required this.onPinWidget,
    required this.onReturn,
    super.key,
  });

  /// Os passos que faltam, na ordem do cartão.
  final List<SetupStep> steps;

  /// "Agora não".
  final Future<void> Function() onDismiss;

  /// Pede ao aparelho para pôr o widget na tela inicial.
  final Future<void> Function() onPinWidget;

  /// Chamado na volta de um passo, para conferir de novo o que falta.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.xl),
      child: CajuiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CajuiSectionTitle('Primeiros passos'),
            for (final step in steps) _row(context, step),
            Align(
              alignment: Alignment.centerRight,
              child: CajuiButton(
                label: 'Agora não',
                variant: CajuiButtonVariant.ghost,
                size: CajuiButtonSize.compact,
                onPressed: () => unawaited(onDismiss()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, SetupStep step) {
    final (title, subtitle, icon) = _texts(step);
    return CajuiListRow(
      title: title,
      subtitle: subtitle,
      leading: CajuiIcon(icon),
      trailing: const CajuiIcon(CajuiIconData.chevronRight),
      semanticLabel: title,
      onPressed: () => unawaited(_go(context, step)),
    );
  }

  static (String, String, CajuiIconData) _texts(SetupStep step) =>
      switch (step) {
        SetupStep.names => (
          'Cadastre os nomes da casa',
          'Para o Pix entre vocês não contar como gasto',
          CajuiIconData.wallet,
        ),
        SetupStep.notifications => (
          'Lance pelas notificações do banco',
          'O Cajui lê o aviso do banco e lança sozinho',
          CajuiIconData.receipt,
        ),
        SetupStep.widget => (
          'Ponha o Cajui na tela inicial',
          'A sobra do mês à vista, sem abrir o app',
          CajuiIconData.chart,
        ),
        SetupStep.cardLimits => (
          'Informe o limite dos cartões',
          'Para ver quanto do limite já foi usado',
          CajuiIconData.card,
        ),
      };

  /// Leva ao lugar e, na volta, confere de novo o que falta.
  Future<void> _go(BuildContext context, SetupStep step) async {
    await switch (step) {
      SetupStep.names =>
        context.coordinator(settingsCoordinatorProvider).openHouseholdNames(),
      SetupStep.notifications =>
        context.coordinator(settingsCoordinatorProvider).openSettings(),
      SetupStep.widget => onPinWidget(),
      SetupStep.cardLimits =>
        context.coordinator(cardsCoordinatorProvider).openCards(),
    };
    onReturn();
  }
}
