import 'package:cajui/src/features/assistant/application/proposal_field.dart';
import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O campo da ficha que se digita: um nome, um valor em reais ou uma
/// quantidade fora das mais comuns. "Pronto" só responde ao que serve.
class TypedValueEditor extends StatefulWidget {
  /// Cria o campo de [field].
  const new({required this.field, required this.onValue, super.key});

  /// O campo.
  final ProposalField field;

  /// Recebe o texto, os centavos ou a quantidade.
  final ValueChanged<Object> onValue;

  @override
  State<TypedValueEditor> createState() => _TypedValueEditorState();
}

class _TypedValueEditorState extends State<TypedValueEditor> {
  static const _longestName = 60;
  static const _longestCount = 3;

  late final _text = TextEditingController(
    text: _isMoney ? '' : '${widget.field.value ?? ''}',
  )..addListener(() => setState(() {}));
  late int _cents = switch (widget.field.value) {
    final int cents when _isMoney => cents,
    _ => 0,
  };

  bool get _isMoney => widget.field.kind == ProposalFieldKind.money;
  bool get _isCount => widget.field.kind == ProposalFieldKind.count;

  /// O que será mandado; nulo enquanto não serve.
  Object? get _value {
    if (_isMoney) return _cents > 0 ? _cents : null;
    final text = _text.text.trim();
    if (_isCount) return int.tryParse(text);
    return text.isEmpty ? null : text;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (_value case final value?) widget.onValue(value);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.sm,
    children: [
      if (_isMoney) _amount() else _typed(),
      CajuiButton(
        label: 'Pronto',
        variant: CajuiButtonVariant.secondary,
        onPressed: _value == null ? null : _send,
      ),
    ],
  );

  Widget _amount() => CajuiAmountField(
    label: widget.field.label,
    initialCents: _cents,
    onChanged: (cents) => setState(() => _cents = cents),
  );

  Widget _typed() => CajuiTextField(
    label: _isCount ? 'Outra quantidade' : widget.field.label,
    controller: _text,
    maxLength: _isCount ? _longestCount : _longestName,
    keyboardType: _isCount ? TextInputType.number : null,
    inputFormatters: [if (_isCount) FilteringTextInputFormatter.digitsOnly],
    textInputAction: TextInputAction.done,
    onSubmitted: (_) => _send(),
  );
}
