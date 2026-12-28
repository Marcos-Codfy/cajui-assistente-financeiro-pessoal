import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode_row.dart';
import 'package:cajui/src/features/assistant/presentation/juju_voice_row.dart';
import 'package:cajui/src/features/home_widget/presentation/home_widget_row.dart';
import 'package:cajui/src/features/notifications/presentation/bank_notifications_row.dart';
import 'package:cajui/src/features/reminders/presentation/due_reminders_row.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_state.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_view_model.dart';
import 'package:cajui/src/features/settings/presentation/settings/widgets/household_names_row.dart';
import 'package:cajui/src/features/settings/presentation/settings_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a pessoa regula no app: a chave de acesso, as notificações do banco,
/// o tema e o retorno sensorial. O plano, os cartões e as dívidas moram no Início, junto do
/// mês, como na planilha.
///
/// Nada de servidor: o celular sincroniza sozinho (ADR-020), e o que havia
/// aqui para mandar e para cadastrar aparelho deixou de existir.
class SettingsPage extends ConsumerWidget {
  /// Cria a tela de ajustes.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(settingsViewModelProvider);
    return CajuiScreen(
      title: 'Ajustes',
      onBack: context.back,
      // A rolagem em profundidade e a entrada de câmera (ADR-028).
      depth: true,
      cinematic: true,
      children: switch (state) {
        SettingsReady() => _rows(context, ref, state),
      },
    );
  }

  List<Widget> _rows(
    BuildContext context,
    WidgetRef ref,
    SettingsReady state,
  ) => [
    const CajuiSectionTitle('Aparência e toque'),
    ..._appearance(ref, state),
    ..._feedback(ref, state),
    if (state.isPhone) ...[
      const CajuiSectionTitle('Juju'),
      const JujuModeRow(),
      const JujuVoiceRow(),
      const CajuiSectionTitle('Automático'),
      const BankNotificationsRow(),
      const DueRemindersRow(),
      const HomeWidgetRow(),
    ],
    const CajuiSectionTitle('Casa e ajuda'),
    if (state.isPhone) HouseholdNamesRow(count: state.householdNamesCount),
    _access(context, ref, state),
    _opens(
      title: 'Como o Cajui conta',
      subtitle: 'O que é cada número: renda, gastos, vale e cartão',
      onPressed: () =>
          context.coordinator(settingsCoordinatorProvider).openHelp(),
    ),
  ];

  /// A chave de acesso aparece só no celular: na consulta, o que o
  /// navegador guarda pode ser a sessão do código (ADR-027), e mostrá-la
  /// como "a chave" ensinaria a copiar um token que só lê e vence em trinta
  /// dias. No lugar dela, a consulta tem o "Sair" que a tela de entrada
  /// promete.
  Widget _access(BuildContext context, WidgetRef ref, SettingsReady state) {
    if (state.isPhone) {
      return _opens(
        title: 'Chave de acesso',
        subtitle: 'Para entrar na consulta pela web de outro computador',
        onPressed: () =>
            context.coordinator(settingsCoordinatorProvider).openHouseholdKey(),
      );
    }
    return CajuiListRow(
      title: 'Sair',
      subtitle:
          'Este navegador esquece a entrada; para voltar, o código '
          'do autenticador',
      semanticLabel: 'Sair deste navegador',
      onPressed: () => _signOut(context, ref),
    );
  }

  /// Volta ao começo e esquece a entrada: a tela de entrada toma o lugar da
  /// casca, e Ajustes não pode ficar empilhado por cima dela. O ViewModel
  /// é lido antes de a tela sair, porque depois o `ref` já não vale.
  static Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final viewModel = _of(ref);
    context.navigator.popToRoot();
    await viewModel.signOut();
  }

  /// O ViewModel é lido na hora do toque, e não guardado: cada troca o
  /// refaz, e o de antes já não responde.
  static SettingsViewModel _of(WidgetRef ref) =>
      ref.read(settingsViewModelProvider.notifier);

  Widget _opens({
    required String title,
    required String subtitle,
    required VoidCallback onPressed,
  }) => CajuiListRow(
    title: title,
    subtitle: subtitle,
    trailing: const CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: '$title, abrir',
    onPressed: onPressed,
  );

  /// O tema: o app nasce claro, e o escuro é escolha de quem usa.
  List<Widget> _appearance(WidgetRef ref, SettingsReady state) => [
    CajuiListRow(
      title: 'Tema escuro',
      subtitle: 'O app abre no claro; o escuro fica se você ligar',
      trailing: CajuiSwitch(
        value: state.darkTheme,
        semanticLabel: 'Tema escuro',
        onChanged: (enabled) => _of(ref).setDarkTheme(enabled: enabled),
      ),
    ),
  ];

  /// Som e vibração: valem na hora, sem botão de salvar.
  List<Widget> _feedback(WidgetRef ref, SettingsReady state) => [
    CajuiListRow(
      title: 'Sons',
      subtitle: 'Toques suaves ao tocar, salvar e confirmar',
      trailing: CajuiSwitch(
        value: state.soundEnabled,
        semanticLabel: 'Sons',
        onChanged: (enabled) => _of(ref).setSound(enabled: enabled),
      ),
    ),
    CajuiListRow(
      title: 'Vibração',
      subtitle: 'Um toque leve junto de cada ação',
      trailing: CajuiSwitch(
        value: state.hapticsEnabled,
        semanticLabel: 'Vibração',
        onChanged: (enabled) => _of(ref).setHaptics(enabled: enabled),
      ),
    ),
  ];
}
