import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/auth/presentation/household_key/household_key_state.dart';
import 'package:cajui/src/features/auth/presentation/household_key/household_key_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A chave de acesso, para quem precisa dela em outro lugar: entrar na
/// consulta pela web de um computador que ainda não a tem (ADR-020).
///
/// Vem escondida, e aparece com um toque; copiar não exige mostrar. É a
/// única tela do app que exibe um segredo, e por isso ela é curta.
class HouseholdKeyPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = CajuiTheme.of(context);
    final state = ref.watch(householdKeyViewModelProvider);
    return CajuiScreen(
      title: 'Chave de acesso',
      onBack: context.back,
      children: switch (state) {
        HouseholdKeyMissing() => [_explanation(theme, hasKey: false)],
        HouseholdKeyAvailable() => [
          _explanation(theme, hasKey: true),
          ..._key(context, ref, theme, state),
        ],
      },
    );
  }

  Widget _explanation(CajuiThemeData theme, {required bool hasKey}) => Text(
    hasKey
        ? 'É com ela que este celular, o outro e a consulta na web '
              'falam com o seu servidor. Para entrar na web de um '
              'computador novo, copie e cole lá.'
        : 'Este app foi montado sem a chave de acesso: ele funciona '
              'sozinho, sem servidor. O APK de uso vem com ela.',
    style: theme.typography.body.copyWith(color: theme.colors.text.muted),
  );

  List<Widget> _key(
    BuildContext context,
    WidgetRef ref,
    CajuiThemeData theme,
    HouseholdKeyAvailable state,
  ) {
    // Lido na hora do toque: o ViewModel é refeito quando o que ele
    // observa muda, e o de antes já não responde.
    HouseholdKeyViewModel viewModel() =>
        ref.read(householdKeyViewModelProvider.notifier);
    return [
      const SizedBox(height: CajuiSpacing.xl),
      _secret(theme, state),
      const SizedBox(height: CajuiSpacing.lg),
      CajuiButton(
        label: 'Copiar',
        expand: true,
        onPressed: () => _copy(context, viewModel()),
      ),
      const SizedBox(height: CajuiSpacing.sm),
      CajuiButton(
        label: state.shown ? 'Esconder' : 'Mostrar',
        variant: CajuiButtonVariant.ghost,
        expand: true,
        onPressed: () => viewModel().toggleVisibility(),
      ),
    ];
  }

  /// A chave à mostra, ou só os pontos quando escondida.
  static Widget _secret(CajuiThemeData theme, HouseholdKeyAvailable state) =>
      Text(
        state.shown ? state.key : '•' * 24,
        style: theme.typography.body,
        semanticsLabel: state.shown ? 'A chave de acesso' : 'Chave escondida',
      );

  /// O retorno de "guardado" é lido antes de esperar: a tela pode sair
  /// enquanto a área de transferência responde.
  static Future<void> _copy(
    BuildContext context,
    HouseholdKeyViewModel viewModel,
  ) async {
    final feedback = CajuiFeedbackScope.of(context);
    if (await viewModel.copy()) feedback.saved();
  }
}
