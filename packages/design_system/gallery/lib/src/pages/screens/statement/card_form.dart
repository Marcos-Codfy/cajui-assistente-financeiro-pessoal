import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/form_actions.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';

/// Os campos do cartão, com a prévia do plástico no alto. Escrever o nome de
/// um banco já escolhe a cor dele, até a pessoa escolher outra.
///
/// Não há campo de número de cartão: a fatura sai das compras lançadas.
class CardForm extends StatefulWidget {
  /// Cria o formulário; com [card], abre para corrigir.
  const new({this.card, super.key});

  /// O cartão que está sendo corrigido.
  final CardSample? card;

  @override
  State<CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<CardForm> {
  late String _name = widget.card?.name ?? '';
  late CajuiCardSkin _skin = widget.card?.skin ?? CajuiCardSkin.cajui;
  late int _closing = widget.card?.closingDay ?? 1;
  late int _due = widget.card?.dueDay ?? 8;
  late int _limit = widget.card?.limit ?? 0;
  late bool _chosen = widget.card != null;

  static const _gap = SizedBox(height: CajuiSpacing.lg);
  static const _lastDay = 31;

  void _rename(String name) => setState(() {
    _name = name;
    if (!_chosen) _skin = CajuiCardSkin.guess(name) ?? CajuiCardSkin.cajui;
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _preview(),
      _gap,
      const CajuiSectionTitle('Banco e cor'),
      CajuiCardSkinPicker(
        selected: _skin,
        onChanged: (skin) => setState(() {
          _skin = skin;
          _chosen = true;
        }),
      ),
      _gap,
      SampleTextField(
        label: 'Nome do cartão',
        text: _name,
        hint: 'Como você chama',
        onChanged: _rename,
      ),
      _gap,
      _limitField(),
      _gap,
      _day('Fecha no dia', _closing, (day) => _closing = day),
      _gap,
      _day('Vence no dia', _due, (day) => _due = day),
      if (widget.card != null) ...[_gap, FormActions.remove('Apagar cartão')],
    ],
  );

  Widget _preview() => CajuiCreditCard3D(
    name: _name.trim().isEmpty ? 'Seu cartão' : _name.trim(),
    detail: 'fecha dia $_closing · vence dia $_due',
    usedCents: widget.card?.used ?? 0,
    limitCents: _limit > 0 ? _limit : null,
    skin: _skin,
  );

  Widget _limitField() => CajuiAmountField(
    label: 'Limite (opcional)',
    helper: 'Serve só para mostrar quanto do limite está tomado',
    initialCents: _limit,
    onChanged: (cents) => setState(() => _limit = cents),
  );

  Widget _day(String label, int value, ValueSetter<int> set) => CajuiStepper(
    label: label,
    value: value,
    min: 1,
    max: _lastDay,
    onChanged: (day) => setState(() => set(day)),
  );
}
