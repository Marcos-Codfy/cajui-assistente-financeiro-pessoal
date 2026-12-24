import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _sized(Widget child) => SizedBox(width: 340, child: child);

/// Os dois contadores da compra parcelada: um muda o limite do outro, como no
/// formulário do app.
class _LiveStepper extends StatefulWidget {
  const new();

  @override
  State<_LiveStepper> createState() => _LiveStepperState();
}

class _LiveStepperState extends State<_LiveStepper> {
  int _total = 10;
  int _current = 4;

  String get _paid => switch (_current - 1) {
    0 => 'é a primeira',
    1 => '1 já foi paga',
    final count => '$count já foram pagas',
  };

  @override
  Widget build(BuildContext context) => Column(
    spacing: CajuiSpacing.md,
    children: [
      CajuiStepper(
        label: 'Quantas parcelas ao todo',
        value: _total,
        min: 1,
        max: 48,
        onChanged: (value) => setState(() {
          _total = value;
          if (_current > value) _current = value;
        }),
      ),
      CajuiStepper(
        label: 'Qual vem na próxima fatura',
        helper: _paid,
        value: _current,
        min: 1,
        max: _total,
        onChanged: (value) => setState(() => _current = value),
      ),
    ],
  );
}

DocSpecimen _at(String label, String api, int value) => (
  label: label,
  api: api,
  builder: (_) => _sized(
    CajuiStepper(
      label: 'Vence no dia',
      value: value,
      min: 1,
      max: 31,
      onChanged: (_) {},
    ),
  ),
);

/// O contador: um número pequeno que se ajusta sem abrir o teclado.
final ComponentDoc stepperDoc = ComponentDoc(
  name: 'Contador',
  api: 'CajuiStepper',
  summary:
      'Um número pequeno com menos e mais: o dia do vencimento, quantas '
      'parcelas. Segurar o botão faz o número correr.',
  exampleWidth: 360,
  example: (_) => const _LiveStepper(),
  useWhen: const [
    'Para números inteiros de faixa curta: dia do mês, quantidade de parcelas.',
    'Quando o número quase sempre está perto do que já aparece.',
  ],
  avoidWhen: const [
    'Para dinheiro: use o campo de valor (CajuiAmountField).',
    'Para uma escolha com nome: use a escolha em chips (CajuiChipRow).',
  ],
  variants: [
    (
      label: 'Com a consequência embaixo',
      api: "helper: '3 já foram pagas'",
      builder: (_) => _sized(
        CajuiStepper(
          label: 'Qual vem na próxima fatura',
          helper: '3 já foram pagas',
          value: 4,
          onChanged: (_) {},
        ),
      ),
    ),
  ],
  states: [
    _at('No meio da faixa', 'value: 12', 12),
    _at('No menor valor: o menos desliga', 'value: 1, min: 1', 1),
    _at('No maior valor: o mais desliga', 'value: 31, max: 31', 31),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O que se conta.',
    ),
    (
      name: 'value',
      type: 'int',
      byDefault: null,
      meaning: 'O número de agora. Quem usa guarda o estado.',
    ),
    (
      name: 'onChanged',
      type: 'ValueChanged<int>',
      byDefault: null,
      meaning: 'Recebe o número novo, sempre entre min e max.',
    ),
    (
      name: 'helper',
      type: 'String?',
      byDefault: 'null',
      meaning: 'O que o número quer dizer, embaixo do nome.',
    ),
    (
      name: 'min, max',
      type: 'int',
      byDefault: '0, 99',
      meaning: 'Os limites. Chegando neles, o botão daquele lado desliga.',
    ),
  ],
  code: '''
CajuiStepper(
  label: 'Quantas parcelas ao todo',
  value: form.total,
  min: 1,
  max: 48,
  onChanged: viewModel.setTotal,
)''',
  accessibility: const [
    'Cada botão diz o que faz: "Diminuir: Vence no dia".',
    'O leitor de tela também ajusta pelo próprio número, com o gesto de aumentar e diminuir.',
    'Os botões têm a área mínima de toque.',
    'Começar a rolar a tela com o dedo no botão não muda o número.',
  ],
  rules: const [
    (
      good: 'Ligue os limites entre si: a parcela atual nunca passa do total.',
      bad: 'Aceitar "parcela 12 de 10" e reclamar só ao guardar.',
    ),
  ],
);
