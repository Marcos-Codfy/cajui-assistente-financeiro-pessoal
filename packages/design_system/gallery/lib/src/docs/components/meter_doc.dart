import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// O medidor sempre acompanhado do texto que diz o mesmo número: é assim
/// que ele aparece no app, e a página mostra do mesmo jeito.
Widget _withText(String text, Widget meter) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  spacing: CajuiSpacing.sm,
  children: [meter, Text(text)],
);

DocSpecimen _used(String label, double value, String text) => (
  label: label,
  api: 'value: $value',
  builder: (_) => _withText(
    text,
    CajuiMeter(
      value: value,
      semanticLabel: 'Contas do mês',
      semanticValue: text,
    ),
  ),
);

/// O medidor: quanto de um limite já foi usado.
final ComponentDoc meterDoc = ComponentDoc(
  name: 'Medidor',
  api: 'CajuiMeter',
  summary:
      'A barra que mostra quanto de um limite já foi usado. É um dos dois '
      'únicos gráficos do app e nunca aparece sem o mesmo número em texto '
      'ao lado.',
  exampleWidth: 360,
  example: (_) => _withText(
    r'R$ 120,00 de R$ 226,47',
    const CajuiMeter(
      value: 0.53,
      semanticLabel: 'Contas do mês',
      semanticValue: r'R$ 120,00 de R$ 226,47',
    ),
  ),
  useWhen: const [
    'Onde há parte e todo: quanto da renda já foi gasto, quanto do vale já foi usado.',
    'Para o progresso de uma dívida: quanto já foi pago do total.',
  ],
  avoidWhen: const [
    'Para comparar categorias entre si: use o gráfico de barras (CajuiBarChart).',
    'Para dividir um total em partes: use o gráfico de anel (CajuiRingChart).',
    'Para o limite do cartão de crédito como se fosse gasto: o cartão é forma de pagamento, e o gasto entra pela categoria da compra.',
  ],
  variants: [
    (
      label: 'Cor do vale',
      api: 'fill: colors.data.voucher',
      builder: (context) => _withText(
        r'R$ 380,00 de R$ 600,00 do vale',
        CajuiMeter(
          value: 0.63,
          fill: CajuiTheme.of(context).colors.data.voucher,
          semanticLabel: 'Vale alimentação do mês',
          semanticValue: r'R$ 380,00 de R$ 600,00',
        ),
      ),
    ),
    (
      label: 'Cor das dívidas',
      api: 'fill: colors.data.debt',
      builder: (context) => _withText(
        '4 de 10 parcelas pagas',
        CajuiMeter(
          value: 0.4,
          fill: CajuiTheme.of(context).colors.data.debt,
          semanticLabel: 'Parcelas da geladeira',
          semanticValue: '4 de 10 parcelas pagas',
        ),
      ),
    ),
  ],
  states: [
    _used('Vazio', 0, r'R$ 0,00 de R$ 226,47'),
    _used('Pela metade', 0.5, r'R$ 113,24 de R$ 226,47'),
    _used('Cheio', 1, r'R$ 226,47 de R$ 226,47'),
    _used('Passou do limite: cor da falta', 1.1, r'Passou R$ 23,75 do limite'),
  ],
  props: const [
    (
      name: 'value',
      type: 'double',
      byDefault: null,
      meaning:
          'A fração usada, de 0 a 1. Acima de 1 passou do limite: a barra '
          'enche e muda para a cor da falta.',
    ),
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que o medidor mede: "Contas do mês".',
    ),
    (
      name: 'semanticValue',
      type: 'String',
      byDefault: null,
      meaning: r'O valor por extenso: "R$ 120,00 de R$ 226,47".',
    ),
    (
      name: 'fill',
      type: 'Color?',
      byDefault: 'colors.data.variable',
      meaning:
          'A cor do preenchimento, sempre de um token de colors.data. '
          'Passado o limite, vale a cor da falta.',
    ),
  ],
  code: r'''
CajuiMeter(
  value: week.spentCents / week.limitCents,
  semanticLabel: 'Contas do mês',
  semanticValue: 'R$ 120,00 de R$ 226,47',
)''',
  accessibility: const [
    r'O leitor de tela ouve o nome e o valor: "Contas do mês, R$ 120,00 de R$ 226,47".',
    'semanticLabel e semanticValue são obrigatórios: o medidor não compila sem o texto equivalente.',
    'Quem usa mostra o mesmo número em texto ao lado, para quem enxerga a barra mas não distingue a cor.',
    'Com movimento reduzido, a barra aparece pronta, sem animar.',
  ],
  rules: const [
    (
      good: r'O medidor e, ao lado, "passou R$ 23,75 do limite".',
      bad: 'Só a barra, contando que a cor da falta diga tudo.',
    ),
    (
      good: 'Um medidor para o dinheiro e outro para o vale, cada um com o seu limite.',
      bad: 'Um medidor só para dinheiro e vale juntos: são moedas diferentes.',
    ),
  ],
);
