import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/form_actions.dart';
import 'package:gallery/src/pages/screens/shared/installments_preview.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';

/// Os campos de uma compra parcelada no cartão. Serve para compra antiga: a
/// pessoa diz em qual parcela está, e a prévia mostra quanto falta.
class InstallmentForm extends StatefulWidget {
  /// Cria o formulário vazio, ou com a compra [name] para corrigir.
  const new({
    this.name = '',
    this.cents = 0,
    this.total = 10,
    this.current = 1,
    this.editing = false,
    super.key,
  });

  /// O que foi comprado.
  final String name;

  /// O valor de cada parcela.
  final int cents;

  /// Quantas parcelas ao todo.
  final int total;

  /// A que vem na próxima fatura.
  final int current;

  /// Se a compra já existe, e por isso pode ser apagada.
  final bool editing;

  @override
  State<InstallmentForm> createState() => _InstallmentFormState();
}

class _InstallmentFormState extends State<InstallmentForm> {
  late int _cents = widget.cents;
  late int _total = widget.total;
  late int _current = widget.current;

  static const _gap = SizedBox(height: CajuiSpacing.lg);
  static const _most = 48;

  String get _paid => switch (_current - 1) {
    0 => 'é a primeira',
    1 => '1 já foi paga',
    final count => '$count já foram pagas',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SampleTextField(
        label: 'O que comprou',
        text: widget.name,
        hint: 'TV, celular, passagem…',
      ),
      _gap,
      CajuiAmountField(
        label: 'Valor de cada parcela',
        initialCents: _cents,
        onChanged: (cents) => setState(() => _cents = cents),
      ),
      _gap,
      ..._counts(),
      _gap,
      InstallmentsPreview(
        cents: _cents,
        left: _total - _current + 1,
        total: _total,
        firstIn: 1,
      ),
      if (widget.editing) ...[_gap, FormActions.remove('Apagar parcela')],
    ],
  );

  /// A parcela atual nunca passa do total: diminuir um puxa o outro.
  List<Widget> _counts() => [
    CajuiStepper(
      label: 'Quantas parcelas ao todo',
      value: _total,
      min: 1,
      max: _most,
      onChanged: (total) => setState(() {
        _total = total;
        if (_current > total) _current = total;
      }),
    ),
    _gap,
    CajuiStepper(
      label: 'Qual vem na próxima fatura',
      helper: _paid,
      value: _current,
      min: 1,
      max: _total,
      onChanged: (current) => setState(() => _current = current),
    ),
  ];
}
