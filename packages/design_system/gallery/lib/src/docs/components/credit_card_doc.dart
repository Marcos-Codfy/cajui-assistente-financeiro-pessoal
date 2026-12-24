import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _card(CajuiCardSkin skin, {int used = 124000}) => SizedBox(
  width: 320,
  child: CajuiCreditCard3D(
    name: skin.isBank ? skin.label : 'Cartão ${skin.label}',
    detail: 'fecha dia 25 · vence dia 5',
    usedCents: used,
    limitCents: 350000,
    skin: skin,
  ),
);

/// O exemplo vivo: a prévia do cartão troca de cor junto com a escolha.
class _LivePicker extends StatefulWidget {
  const new();

  @override
  State<_LivePicker> createState() => _LivePickerState();
}

class _LivePickerState extends State<_LivePicker> {
  CajuiCardSkin _skin = CajuiCardSkin.nubank;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.lg,
    children: [
      _card(_skin),
      CajuiCardSkinPicker(
        selected: _skin,
        onChanged: (skin) => setState(() => _skin = skin),
      ),
    ],
  );
}

/// O cartão de crédito e a escolha da cor dele.
final ComponentDoc creditCardDoc = ComponentDoc(
  name: 'Cartão de crédito',
  api: 'CajuiCreditCard3D',
  summary:
      'O cartão da pessoa, na cor do banco. Inclina com o dedo, e um toque o '
      'vira para mostrar o limite. Ao lado dele, a escolha da cor '
      '(CajuiCardSkinPicker), com os bancos primeiro.',
  exampleWidth: 360,
  example: (_) => const _LivePicker(),
  useWhen: const [
    'Na lista de cartões e no alto da fatura.',
    'No cadastro do cartão, como prévia da cor escolhida.',
  ],
  avoidWhen: const [
    'Para mostrar gasto: cartão é forma de pagamento, e o gasto entra pela categoria da compra.',
    'Para o vale alimentação, que não é cartão de crédito.',
  ],
  variants: [
    for (final skin in const [
      CajuiCardSkin.nubank,
      CajuiCardSkin.itau,
      CajuiCardSkin.inter,
      CajuiCardSkin.cajui,
    ])
      (
        label: skin.label,
        api: 'skin: CajuiCardSkin.${skin.name}',
        builder: (_) => _card(skin),
      ),
  ],
  states: [
    (
      label: 'Perto do limite: toque para virar',
      api: 'usedCents: 301050',
      builder: (_) => _card(CajuiCardSkin.buriti, used: 301050),
    ),
  ],
  props: const [
    (
      name: 'name',
      type: 'String',
      byDefault: null,
      meaning: 'O nome que a pessoa deu ao cartão.',
    ),
    (
      name: 'detail',
      type: 'String',
      byDefault: null,
      meaning: 'Os dias de fechamento e de vencimento. Nunca o número.',
    ),
    (
      name: 'usedCents, limitCents',
      type: 'int',
      byDefault: null,
      meaning: 'O que está em uso e o limite, em centavos.',
    ),
    (
      name: 'skin',
      type: 'CajuiCardSkin',
      byDefault: 'CajuiCardSkin.cajui',
      meaning: 'A cor do plástico.',
    ),
    (
      name: 'logo',
      type: 'ImageProvider?',
      byDefault: 'null',
      meaning: 'O logo que o app fornece; sem ele, as iniciais do banco.',
    ),
    (
      name: 'CajuiCardSkinPicker.selected',
      type: 'CajuiCardSkin',
      byDefault: null,
      meaning: 'A cor escolhida, que já abre à vista.',
    ),
    (
      name: 'CajuiCardSkinPicker.onChanged',
      type: 'ValueChanged<CajuiCardSkin>',
      byDefault: null,
      meaning: 'Recebe a cor tocada.',
    ),
  ],
  code: '''
final skin = CajuiCardSkin.guess(form.name) ?? form.skin;

CajuiCreditCard3D(
  name: form.name,
  detail: form.daysText,
  usedCents: 0,
  limitCents: form.limitCents,
  skin: skin,
)''',
  accessibility: const [
    'O texto do cartão passa no contraste em todas as cores, inclusive sob o brilho.',
    'O leitor de tela ouve um botão só, com o lado que está à mostra.',
    'Cada cor da escolha tem o nome escrito embaixo e é anunciada como escolhida ou não.',
    'No movimento reduzido o cartão fica reto, e virar é uma fusão curta.',
  ],
  rules: const [
    (
      good: 'Sugira o banco pelo nome digitado (CajuiCardSkin.guess) e deixe trocar.',
      bad: 'Pedir o número do cartão para descobrir o banco.',
    ),
  ],
);
