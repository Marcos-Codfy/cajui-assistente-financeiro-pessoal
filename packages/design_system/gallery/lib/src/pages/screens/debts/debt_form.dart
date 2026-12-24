import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/debts/debt_sample.dart';
import 'package:gallery/src/pages/screens/shared/form_actions.dart';
import 'package:gallery/src/pages/screens/shared/installments_preview.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';

/// Os campos da dívida parcelada: para quem, quanto por mês, quantas ao todo
/// e quantas já foram. O resto a tela conta sozinha.
class DebtForm extends StatefulWidget {
  /// Cria o formulário; com [debt], abre para corrigir.
  const new({this.debt, super.key});

  /// A dívida que está sendo corrigida.
  final DebtSample? debt;

  @override
  State<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends State<DebtForm> {
  late int _cents = widget.debt?.perMonth ?? 0;
  late int _total = widget.debt?.total ?? 10;
  late int _paid = widget.debt?.paid ?? 0;
  late int _dueDay = widget.debt?.dueDay ?? 10;
  late String _kind = _kinds.first;
  bool _thisMonth = true;

  static const _kinds = [
    'Empréstimo ou carnê',
    'Financiamento',
    'Devo a alguém',
  ];
  static const _most = 480;
  static const _lastDay = 31;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.lg,
    children: [
      SampleTextField(
        label: 'Para quem você deve',
        text: widget.debt?.creditor ?? '',
        hint: 'Banco, loja, pessoa…',
      ),
      _which(),
      CajuiAmountField(
        label: 'Valor de cada parcela',
        initialCents: _cents,
        onChanged: (cents) => setState(() => _cents = cents),
      ),
      ..._counts(),
      _next(),
      InstallmentsPreview(
        cents: _cents,
        left: _total - _paid,
        total: _total,
        firstIn: _thisMonth ? 0 : 1,
      ),
      if (widget.debt != null) FormActions.remove('Apagar dívida'),
    ],
  );

  Widget _which() => CajuiChipRow<String>(
    semanticLabel: 'Que tipo de dívida',
    options: [for (final kind in _kinds) (id: kind, label: kind)],
    selected: _kind,
    onSelected: (kind) => setState(() => _kind = kind),
  );

  /// As pagas nunca passam do total: diminuir um puxa o outro.
  List<Widget> _counts() => [
    CajuiStepper(
      label: 'Quantas parcelas ao todo',
      value: _total,
      min: 1,
      max: _most,
      onChanged: (total) => setState(() {
        _total = total;
        if (_paid > total) _paid = total;
      }),
    ),
    CajuiStepper(
      label: 'Quantas já pagou',
      value: _paid,
      max: _total,
      onChanged: (paid) => setState(() => _paid = paid),
    ),
    CajuiStepper(
      label: 'Vence no dia',
      value: _dueDay,
      min: 1,
      max: _lastDay,
      onChanged: (day) => setState(() => _dueDay = day),
    ),
  ];

  Widget _next() => CajuiChipRow<bool>(
    semanticLabel: 'Quando vence a próxima parcela',
    options: const [
      (id: true, label: 'A próxima é deste mês'),
      (id: false, label: 'É do mês que vem'),
    ],
    selected: _thisMonth,
    onSelected: (value) => setState(() => _thisMonth = value),
  );
}
