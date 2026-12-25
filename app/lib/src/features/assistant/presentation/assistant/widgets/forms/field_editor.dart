import 'package:cajui/src/features/assistant/application/proposal_field.dart';
import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/typed_value_editor.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Como se preenche um campo da ficha: o dia e a opção com um toque, o valor
/// e o nome digitados.
class FieldEditor extends StatelessWidget {
  /// Cria o preenchimento de [field].
  const new({required this.field, required this.onValue, super.key});

  /// O campo.
  final ProposalField field;

  /// Recebe o valor cru: o dia, os centavos, o texto ou a opção.
  final ValueChanged<Object> onValue;

  /// As quantidades de um toque; as outras se digitam.
  static const _commonTotals = [2, 3, 4, 5, 6, 8, 10, 12, 18, 24];
  static const _commonPaid = [0, 1, 2, 3, 4, 5, 6];
  static const _paid = 'parcelas_pagas';

  @override
  Widget build(BuildContext context) => switch (field.kind) {
    ProposalFieldKind.day => CajuiDayGrid(
      semanticLabel: field.label,
      selected: field.value is int ? field.value! as int : null,
      onSelected: onValue,
    ),
    ProposalFieldKind.choice => _chips([
      for (final option in field.options) (option.label, option.value),
    ]),
    ProposalFieldKind.count => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.sm,
      children: [
        _chips([
          for (final count in field.name == _paid ? _commonPaid : _commonTotals)
            ('$count', count),
        ]),
        TypedValueEditor(field: field, onValue: onValue),
      ],
    ),
    ProposalFieldKind.text ||
    ProposalFieldKind.money => TypedValueEditor(field: field, onValue: onValue),
  };

  Widget _chips(List<(String, Object)> options) => Wrap(
    spacing: CajuiSpacing.sm,
    children: [
      for (final (label, value) in options)
        CajuiChip(
          label: label,
          selected: value == field.value,
          exclusive: true,
          onSelected: (_) => onValue(value),
        ),
    ],
  );
}
