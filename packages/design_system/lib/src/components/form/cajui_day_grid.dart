import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:flutter/widgets.dart';

/// Os dias do mês, de 1 a 31, para escolher o dia em que algo se repete: o
/// fechamento da fatura, o vencimento da conta.
///
/// Não é um calendário: não há mês nem dia da semana, porque a conta vence
/// sempre no dia 10, caia onde cair.
class CajuiDayGrid extends StatelessWidget {
  /// Cria a grade, com [selected] marcado.
  const new({
    required this.onSelected,
    required this.semanticLabel,
    this.selected,
    super.key,
  });

  /// O dia escolhido.
  final int? selected;

  /// Avisa o dia tocado.
  final ValueChanged<int>? onSelected;

  /// O que se escolhe: "Vencimento".
  final String semanticLabel;

  static const _columns = 7;
  static const _days = 31;
  static const _radius = BorderRadius.all(CajuiRadius.sm);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var first = 1; first <= _days; first += _columns)
          Row(
            children: [
              for (var day = first; day < first + _columns; day++)
                Expanded(
                  child: day > _days ? const SizedBox() : _day(context, day),
                ),
            ],
          ),
      ],
    ),
  );

  Widget _day(BuildContext context, int day) {
    final choose = onSelected;
    final isSelected = day == selected;
    return CajuiPressable(
      onPressed: choose == null ? null : () => choose(day),
      selected: isSelected,
      touch: CajuiTouch.card,
      fill: true,
      radius: _radius,
      semanticLabel: 'dia $day',
      builder: (context, states) => _face(context, day, isSelected, states),
    );
  }

  Widget _face(
    BuildContext context,
    int day,
    bool isSelected,
    Set<WidgetState> states,
  ) {
    final theme = CajuiTheme.of(context);
    final colors = theme.colors;
    final isLifted =
        states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered);
    final resting = colors.action.primary.withValues(alpha: isLifted ? .16 : 0);
    return AnimatedContainer(
      duration: CajuiDurations.fast,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSelected ? colors.action.primary : resting,
        borderRadius: _radius,
      ),
      child: Text(
        '$day',
        style: theme.typography.label.copyWith(
          color: isSelected ? colors.text.onAction : colors.text.primary,
        ),
      ),
    );
  }
}
