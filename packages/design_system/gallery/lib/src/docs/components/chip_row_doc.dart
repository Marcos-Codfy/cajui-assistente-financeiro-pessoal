import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

enum _Paid { account, card, voucher }

/// O exemplo vivo: como a pessoa pagou.
class _LiveRow extends StatefulWidget {
  const new();

  @override
  State<_LiveRow> createState() => _LiveRowState();
}

class _LiveRowState extends State<_LiveRow> {
  _Paid _paid = _Paid.account;

  @override
  Widget build(BuildContext context) => CajuiChipRow<_Paid>(
    semanticLabel: 'Como pagou',
    options: const [
      (id: _Paid.account, label: 'Pix ou débito'),
      (id: _Paid.card, label: 'Cartão Ipê'),
      (id: _Paid.voucher, label: 'Vale'),
    ],
    selected: _paid,
    onSelected: (paid) => setState(() => _paid = paid),
  );
}

/// A escolha em chips: uma opção entre poucas, com todas à vista.
final ComponentDoc chipRowDoc = ComponentDoc(
  name: 'Escolha em chips',
  api: 'CajuiChipRow',
  summary:
      'Escolha única entre poucas opções, todas à vista: como pagou, de onde '
      'veio, a parte da tela que se quer ver. Sempre há uma marcada.',
  exampleWidth: 360,
  example: (_) => const _LiveRow(),
  useWhen: const [
    'Para escolher uma entre duas e seis opções curtas.',
    'Para trocar a parte de uma tela: "Para onde foi" e "A conta".',
  ],
  avoidWhen: const [
    'Para marcar várias ao mesmo tempo: use chips soltos (CajuiChip).',
    'Para muitas opções: use o campo de escolha (CajuiSelectField).',
  ],
  variants: [
    (
      label: 'Duas partes de uma tela',
      api: 'CajuiChipRow<bool>',
      builder: (_) => CajuiChipRow<bool>(
        semanticLabel: 'Parte do mês',
        options: const [
          (id: false, label: 'Para onde foi'),
          (id: true, label: 'A conta'),
        ],
        selected: false,
        onSelected: (_) {},
      ),
    ),
    (
      label: 'Quebra a linha quando não cabe',
      api: 'options: cinco opções',
      builder: (_) => SizedBox(
        width: 300,
        child: CajuiChipRow<int>(
          semanticLabel: 'De onde veio',
          options: const [
            (id: 0, label: 'Presente'),
            (id: 1, label: 'Trabalho extra'),
            (id: 2, label: 'Venda'),
            (id: 3, label: 'Reembolso'),
            (id: 4, label: 'Outro'),
          ],
          selected: 1,
          onSelected: (_) {},
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que se escolhe, para o leitor de tela.',
    ),
    (
      name: 'options',
      type: 'List<({T id, String label})>',
      byDefault: null,
      meaning: 'As opções, na ordem da tela.',
    ),
    (name: 'selected', type: 'T', byDefault: null, meaning: 'A opção marcada.'),
    (
      name: 'onSelected',
      type: 'ValueChanged<T>',
      byDefault: null,
      meaning: 'Recebe a opção tocada. Tocar a já marcada não avisa.',
    ),
  ],
  code: '''
CajuiChipRow<PaymentMethod>(
  semanticLabel: 'Como pagou',
  options: [
    for (final method in methods) (id: method, label: method.name),
  ],
  selected: form.method,
  onSelected: viewModel.payWith,
)''',
  accessibility: const [
    'O leitor de tela ouve o nome do grupo e trata os chips como opções exclusivas.',
    'O marcado ganha o visto, e não só a cor.',
  ],
  rules: const [
    (
      good: 'Já traga marcada a opção mais comum.',
      bad: 'Usar para ligar e desligar: tocar a marcada não a desmarca.',
    ),
  ],
);
