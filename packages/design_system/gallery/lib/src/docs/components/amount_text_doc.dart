import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

DocSpecimen _tone(String label, CajuiAmountTone tone, int cents) => (
  label: label,
  api: 'tone: CajuiAmountTone.${tone.name}',
  builder: (_) => CajuiAmountText(cents, tone: tone),
);

/// O valor em dinheiro: todo número em reais que aparece no app.
final ComponentDoc amountTextDoc = ComponentDoc(
  name: 'Valor em dinheiro',
  api: 'CajuiAmountText',
  summary:
      'Um valor em reais, recebido em centavos inteiros e escrito com '
      'algarismos tabulares, para que as colunas de uma lista se alinhem. '
      'CajuiRollingAmount é o mesmo valor rolando até o número novo.',
  example: (_) => const CajuiAmountText(
    184250,
    large: true,
    tone: CajuiAmountTone.positive,
  ),
  useWhen: const [
    'Sempre que um valor em reais aparecer na tela: lista, cartão ou aviso.',
    'O número-manchete da tela, com large: true.',
    'Um número que muda diante da pessoa, como a sobra depois de um lançamento: use CajuiRollingAmount.',
  ],
  avoidWhen: const [
    'Para um valor dentro de uma frase: escreva com BrlFormatter.format no próprio texto.',
    'Para somar dinheiro e vale alimentação num número só: são moedas diferentes e aparecem em dois valores, cada um com o seu rótulo.',
    'Para o valor que a pessoa digita: use o campo de valor (CajuiAmountField).',
  ],
  variants: [
    _tone('Neutro', CajuiAmountTone.neutral, 3840),
    _tone('De apoio', CajuiAmountTone.muted, 12990),
    _tone('Sobra', CajuiAmountTone.positive, 42000),
    _tone('Falta', CajuiAmountTone.shortfall, -2375),
    _tone('Destaque', CajuiAmountTone.accent, 60000),
    (
      label: 'Manchete',
      api: 'large: true, hideZeroCents: true',
      builder: (_) =>
          const CajuiAmountText(320000, large: true, hideZeroCents: true),
    ),
  ],
  states: [
    (
      label: 'Valor negativo, com o sinal de menos tipográfico',
      api: 'CajuiAmountText(-2375)',
      builder: (_) => const CajuiAmountText(-2375),
    ),
    (
      label: 'Rolando até o valor novo',
      api: 'CajuiRollingAmount(cents, from: 0)',
      builder: (_) => const CajuiRollingAmount(
        42000,
        from: 0,
        large: true,
        tone: CajuiAmountTone.positive,
      ),
    ),
    (
      label: 'Dinheiro e vale lado a lado, sem somar',
      api: 'dois valores, dois rótulos',
      builder: (_) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dinheiro'),
          CajuiAmountText(184250),
          Text('Vale alimentação'),
          CajuiAmountText(60000, tone: CajuiAmountTone.accent),
        ],
      ),
    ),
  ],
  props: const [
    (
      name: 'cents',
      type: 'int',
      byDefault: null,
      meaning:
          'O valor, em centavos inteiros: nunca double, para não perder '
          'centavo em arredondamento.',
    ),
    (
      name: 'tone',
      type: 'CajuiAmountTone',
      byDefault: 'neutral',
      meaning:
          'O papel do valor: neutral, muted, positive (sobra), shortfall '
          '(falta) ou accent (destaque).',
    ),
    (
      name: 'large',
      type: 'bool',
      byDefault: 'false',
      meaning:
          'Valor em destaque (28) em vez de valor de lista (16); no grande, '
          r'o "R$" fica menor e mais claro.',
    ),
    (
      name: 'hideZeroCents',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Omite ",00": só para número-manchete.',
    ),
    (
      name: 'from',
      type: 'int?',
      byDefault: null,
      meaning:
          'Só em CajuiRollingAmount: de onde a contagem parte ao aparecer. '
          'Sem isto, o valor só rola quando muda.',
    ),
  ],
  code: '''
CajuiAmountText(
  month.leftoverCents,
  large: true,
  tone: CajuiAmountTone.positive,
)''',
  accessibility: const [
    r'O leitor de tela ouve o valor por extenso, "R$ 1.842,50", e não os pedaços do texto.',
    'CajuiRollingAmount anuncia só o valor final, uma vez, e não cada quadro da contagem.',
    'A cor é reforço, nunca o único sinal: quem usa põe ao lado o rótulo em texto, como "sobram" ou "faltam".',
  ],
  rules: const [
    (
      good: 'Dinheiro e vale alimentação em dois valores, cada um com o rótulo da sua moeda.',
      bad: 'Somar o vale ao dinheiro num total só, como se pagassem as mesmas contas.',
    ),
    (
      good: r'Dar a falta com o tom shortfall e a frase "faltam R$ 23,75 para fechar".',
      bad: 'Contar só com a cor para dizer que o valor é ruim.',
    ),
  ],
);
