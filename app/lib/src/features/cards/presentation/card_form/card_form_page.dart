import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/application/bank_logos.dart';
import 'package:cajui/src/features/cards/presentation/card_form/card_form_state.dart';
import 'package:cajui/src/features/cards/presentation/card_form/card_form_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cadastrar ou editar um cartão, vendo como ele fica: nome, banco, dias de
/// fechamento e de vencimento e, se quiser, o limite (RN-302).
///
/// Não existe campo para o número do cartão, nem para os últimos dígitos: o
/// que não é guardado não vaza.
class CardFormPage extends ConsumerStatefulWidget {
  /// Cria a tela; com [card], abre para editar.
  const new({this.card, super.key});

  /// O cartão a editar; nulo num cadastro novo.
  final CreditCard? card;

  @override
  ConsumerState<CardFormPage> createState() => _CardFormPageState();
}

class _CardFormPageState extends ConsumerState<CardFormPage> {
  final _name = TextEditingController();
  int _closingDay = 1;
  int _dueDay = 10;
  int _limitCents = 0;
  CajuiCardSkin _skin = CajuiCardSkin.cajui;

  /// Escolhida à mão, a cor não muda mais com o nome.
  bool _skinWasPicked = false;

  static const _gap = SizedBox(height: CajuiSpacing.lg);
  static const _lastDay = 31;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    if (card == null) return;
    _name.text = card.name;
    _closingDay = card.closingDay;
    _dueDay = card.dueDay;
    _limitCents = card.creditLimit?.cents ?? 0;
    _skin = CajuiCardSkin.of(card.skin);
    _skinWasPicked = true;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// O nome do banco já pinta o cartão: quem escreve "Nubank" não precisa
  /// procurar o roxo.
  void _onName(String text) => setState(() {
    if (_skinWasPicked) return;
    _skin = CajuiCardSkin.guess(text) ?? CajuiCardSkin.cajui;
  });

  CardDraft get _draft => (
    id: widget.card?.id,
    name: _name.text,
    closingDay: _closingDay,
    dueDay: _dueDay,
    creditLimit: _limitCents > 0 ? Money.fromCents(_limitCents) : null,
    // O tom de sempre não se grava: o cartão viaja como antes.
    skin: _skin == CajuiCardSkin.cajui ? null : _skin.slug,
  );

  void _closeWhenSaved(CardFormState? before, CardFormState now) {
    switch (now) {
      case CardFormSaved():
        CajuiFeedbackScope.of(context).saved();
        context.back();
      case CardFormRemoved():
        // `true` diz à fatura, embaixo, que o cartão dela não existe mais.
        context.navigator.pop(true);
      case CardFormEditing() || CardFormSaving():
        return;
    }
  }

  ImageProvider? _logoOf(CajuiCardSkin skin) =>
      ref.watch(bankLogoProvider(skin)).value;

  @override
  Widget build(BuildContext context) {
    ref.listen(cardFormProvider, _closeWhenSaved);
    final form = ref.watch(cardFormProvider);
    final model = ref.read(cardFormProvider.notifier);
    final saving = form is CardFormSaving;
    return CajuiScreen(
      title: widget.card == null ? 'Cadastrar cartão' : 'Editar cartão',
      onBack: context.back,
      footer: _save(model, saving: saving),
      children: [
        _plastic(),
        _gap,
        _skins(),
        _gap,
        ..._fields(),
        if (form case CardFormEditing(:final dayProblem?)) ...[
          _gap,
          CajuiNotice(what: dayProblem),
        ],
        if (widget.card case final card?) ...[
          _gap,
          _remove(model, card, saving: saving),
        ],
      ],
    );
  }

  Widget _save(CardFormViewModel model, {required bool saving}) => CajuiButton(
    label: 'Guardar',
    expand: true,
    loading: saving,
    onPressed: _name.text.trim().isNotEmpty && !saving
        ? () => unawaited(model.save(_draft))
        : null,
  );

  Widget _remove(
    CardFormViewModel model,
    CreditCard card, {
    required bool saving,
  }) => CajuiButton(
    label: 'Apagar cartão',
    icon: CajuiIconData.trash,
    variant: CajuiButtonVariant.ghost,
    expand: true,
    onPressed: saving ? null : () => unawaited(model.remove(card)),
  );

  Widget _skins() => CajuiCardSkinPicker(
    selected: _skin,
    logoOf: _logoOf,
    onChanged: (skin) => setState(() {
      _skin = skin;
      _skinWasPicked = true;
    }),
  );

  Widget _plastic() {
    final name = _name.text.trim();
    return CajuiCreditCard3D(
      name: name.isEmpty ? 'Seu cartão' : name,
      detail: 'fecha dia $_closingDay · vence dia $_dueDay',
      usedCents: 0,
      limitCents: _limitCents > 0 ? _limitCents : 1,
      skin: _skin,
      logo: _logoOf(_skin),
    );
  }

  List<Widget> _fields() => [
    CajuiTextField(
      label: 'Nome do cartão',
      hint: 'Nubank, Itaú, cartão da loja…',
      controller: _name,
      onChanged: _onName,
    ),
    _gap,
    ..._days(),
    _gap,
    CajuiAmountField(
      label: 'Limite do cartão (opcional)',
      helper: 'Serve só para mostrar quanto do limite está tomado',
      initialCents: _limitCents,
      onChanged: (cents) => setState(() => _limitCents = cents),
    ),
  ];

  List<Widget> _days() => [
    CajuiStepper(
      label: 'Fecha no dia',
      helper: 'A compra feita neste dia já entra na fatura seguinte',
      value: _closingDay,
      min: 1,
      max: _lastDay,
      onChanged: (day) => setState(() => _closingDay = day),
    ),
    _gap,
    CajuiStepper(
      label: 'Vence no dia',
      value: _dueDay,
      min: 1,
      max: _lastDay,
      onChanged: (day) => setState(() => _dueDay = day),
    ),
  ];
}
