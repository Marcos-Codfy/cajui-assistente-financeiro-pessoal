import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// A folha se prende ao pé do que a contém; numa caixa de altura fixa ela
/// aparece como no celular, sem abrir rota por cima da gallery.
Widget _frame(Widget child, {double height = 360}) =>
    SizedBox(width: 340, height: height, child: child);

CajuiListRow _option(String title, {String? subtitle}) => CajuiListRow(
  title: title,
  subtitle: subtitle,
  onPressed: _nothing,
  semanticLabel: title,
);

List<Widget> _categories() => [
  _option('Mercado'),
  _option('Transporte'),
  _option('Farmácia'),
  _option('Lazer'),
];

List<Widget> _payments() => [
  _option('Pix', subtitle: 'sai do saldo agora'),
  _option('Cartão de crédito', subtitle: 'entra na fatura de dezembro'),
  _option('Vale alimentação', subtitle: 'saldo à parte'),
];

/// A folha: o painel que sobe de baixo para as escolhas curtas.
final ComponentDoc sheetDoc = ComponentDoc(
  name: 'Folha',
  api: 'CajuiSheet',
  summary:
      'O painel que sobe de baixo para uma escolha curta: categoria, forma '
      'de pagamento, dia. Ocupa no máximo quatro quintos da tela, e a tela '
      'de trás continua à vista.',
  exampleWidth: 340,
  example: (_) =>
      _frame(CajuiSheet(title: 'Categoria', children: _categories())),
  useWhen: const [
    'Para escolher um item de uma lista curta sem sair da tela: o valor digitado continua lá.',
    'Sempre aberta pela CajuiSheetRoute, que escurece o fundo e fecha com toque fora.',
  ],
  avoidWhen: const [
    'Para um fluxo com vários passos ou um formulário longo: use uma tela (CajuiScreen).',
    'Para avisar de algo: use o aviso (CajuiNotice), que não interrompe.',
    'Para duas ou três opções: use os chips (CajuiChip) na própria tela.',
  ],
  variants: [
    (
      label: 'Lista de opções',
      api: 'children: [CajuiListRow…]',
      builder: (_) =>
          _frame(CajuiSheet(title: 'Categoria', children: _categories())),
    ),
    (
      label: 'Opções com explicação',
      api: 'CajuiListRow(subtitle: …)',
      builder: (_) =>
          _frame(CajuiSheet(title: 'Como foi pago', children: _payments())),
    ),
  ],
  states: [
    (
      label: 'Lista longa: rola por dentro',
      api: 'maxHeight: 80% da tela',
      builder: (_) => _frame(
        CajuiSheet(
          title: 'Dia',
          children: [for (var day = 1; day <= 28; day++) _option('Dia $day')],
        ),
        height: 300,
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O título, anunciado como cabeçalho: "Categoria".',
    ),
    (
      name: 'children',
      type: 'List<Widget>',
      byDefault: null,
      meaning: 'O conteúdo, em geral linhas de lista tocáveis; rola se passar da altura.',
    ),
  ],
  code: '''
final category = await Navigator.of(context).push(
  CajuiSheetRoute<String>(
    builder: (context) => CajuiSheet(
      title: 'Categoria',
      children: [
        for (final name in categories)
          CajuiListRow(
            title: name,
            semanticLabel: name,
            onPressed: () => Navigator.of(context).pop(name),
          ),
      ],
    ),
  ),
);''',
  accessibility: const [
    'O título é anunciado como cabeçalho, para o leitor de tela saber onde está.',
    'Aberta pela CajuiSheetRoute, o fundo tem o nome "Fechar" e fecha ao toque.',
    'No movimento reduzido, a folha aparece sem subir.',
    'Quem usa precisa dar a cada opção tocável um semanticLabel, e devolver o foco ao campo que abriu a folha.',
  ],
  rules: const [
    (
      good: 'Feche a folha ao escolher, devolvendo a escolha para a tela de trás.',
      bad: 'Pedir um botão "Confirmar" depois de tocar a opção.',
    ),
    (
      good: 'Mantenha a folha curta: uma pergunta, uma lista.',
      bad: 'Empilhar campos e botões numa folha, como se fosse uma tela.',
    ),
  ],
);
