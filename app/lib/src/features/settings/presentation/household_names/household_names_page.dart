import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_state.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os nomes de quem divide o orçamento, como aparecem no banco (RN-1070).
///
/// Pix e transferência entre estes nomes é dinheiro mudando de conta dentro
/// da casa: a notificação não lança como gasto, o recebimento não vira
/// renda, e a conferência do comprovante avisa (RN-1072 a RN-1074).
class HouseholdNamesPage extends ConsumerStatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  ConsumerState<HouseholdNamesPage> createState() => _HouseholdNamesPageState();
}

class _HouseholdNamesPageState extends ConsumerState<HouseholdNamesPage> {
  final _name = TextEditingController();

  HouseholdNamesViewModel get _viewModel =>
      ref.read(householdNamesViewModelProvider.notifier);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    _name.clear();
    await _viewModel.add();
  }

  /// O texto sugerido vai para o campo com o cursor no fim, onde falta o
  /// sobrenome.
  void _suggest(String name) {
    final text = _viewModel.suggest(name);
    _name.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(householdNamesViewModelProvider);
    return switch (state) {
      HouseholdNamesEditing() => _editing(context, state),
    };
  }

  Widget _editing(BuildContext context, HouseholdNamesEditing state) {
    return CajuiScreen(
      title: 'Nomes da casa',
      onBack: context.back,
      footer: CajuiButton(
        label: 'Incluir',
        expand: true,
        onPressed: state.canAdd ? _add : null,
      ),
      children: [
        _intro(context),
        const SizedBox(height: CajuiSpacing.xl),
        for (final name in state.names) _row(name),
        if (state.names.isNotEmpty) const SizedBox(height: CajuiSpacing.lg),
        _field(state),
        if (state.suggestions.isNotEmpty) ...[
          const SizedBox(height: CajuiSpacing.md),
          _suggestions(context, state.suggestions),
        ],
      ],
    );
  }

  Widget _intro(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'Pix e transferência entre estes nomes é dinheiro mudando de conta '
      'dentro da casa: não entra como gasto nem como renda.',
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }

  /// O leitor de tela ouve o nome e, logo depois, "Tirar": o botão fica na
  /// mesma linha do nome que ele tira.
  Widget _row(String name) => CajuiListRow(
    title: name,
    trailing: CajuiButton(
      label: 'Tirar',
      variant: CajuiButtonVariant.ghost,
      size: CajuiButtonSize.compact,
      onPressed: () => _viewModel.remove(name),
    ),
  );

  /// Sem sobrenome, "Incluir" fica apagado, e o apoio diz por quê: só o
  /// primeiro nome casaria com qualquer pessoa de mesmo nome.
  Widget _field(HouseholdNamesEditing state) => CajuiTextField(
    label: 'Nome completo',
    controller: _name,
    hint: 'Como aparece no banco',
    helper: state.helper,
    maxLength: state.maxLength,
    textInputAction: TextInputAction.done,
    onChanged: _viewModel.type,
    onSubmitted: (_) async {
      if (state.canAdd) await _add();
    },
  );

  Widget _suggestions(BuildContext context, List<String> names) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dos salários do plano:',
          style: theme.typography.label.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
        const SizedBox(height: CajuiSpacing.sm),
        Wrap(
          spacing: CajuiSpacing.sm,
          runSpacing: CajuiSpacing.sm,
          children: [
            for (final name in names)
              CajuiChip(
                label: name,
                selected: false,
                onSelected: (_) => _suggest(name),
              ),
          ],
        ),
      ],
    );
  }
}
