import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/form_actions.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/card_form.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';
import 'package:gallery/src/pages/screens/statement/installment_form.dart';

/// Os cadastros que saem da tela de cartões: o cartão e a compra parcelada.
abstract final class CardFormVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [..._card(), ..._installment()];

  static List<ScreenVariant> _card() => [
    _form(
      'Cadastrar cartão',
      'Novo cartão',
      'A prévia muda enquanto se preenche. Escrever "Inter" ou "Nubank" no '
          'nome já escolhe a cor do banco. O app nunca pede o número.',
      const CardForm(),
      ready: false,
    ),
    _form(
      'Corrigir cartão',
      'Corrigir cartão',
      'Aberto pelo lápis da fatura. Apagar volta para a lista e deixa '
          'desfazer.',
      const CardForm(card: CardSample.purple),
    ),
  ];

  static List<ScreenVariant> _installment() => [
    _form(
      'Incluir parcela',
      'Incluir parcela',
      'Serve para compra antiga: basta dizer em qual parcela ela está. Sem o '
          'valor, "Guardar" fica desligado.',
      const InstallmentForm(),
      overline: CardSample.purple.name,
      ready: false,
    ),
    _form(
      'Corrigir parcela',
      'Corrigir parcela',
      'A prévia diz quanto falta e em que mês termina.',
      const InstallmentForm(
        name: 'Geladeira',
        cents: 15000,
        current: 4,
        editing: true,
      ),
      overline: CardSample.purple.name,
    ),
  ];

  static ScreenVariant _form(
    String label,
    String title,
    String note,
    Widget form, {
    String? overline,
    bool ready = true,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: title,
      overline: overline,
      onBack: DemoNav.pop(context),
      footer: FormActions.save(ready: ready),
      children: [form],
    ),
  );
}
