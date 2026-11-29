import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// As portas de menos uso da tela de Ajustes, que ficam guardadas no "Mais".
List<Widget> _lessUsed() => const [
  CajuiListRow(
    title: 'Exportar a planilha',
    trailing: CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: 'Exportar a planilha',
    onPressed: _nothing,
  ),
  CajuiListRow(
    title: 'Dívidas',
    subtitle: 'Parcelas e quanto falta',
    trailing: CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: 'Dívidas, parcelas e quanto falta',
    onPressed: _nothing,
  ),
];

/// O expansível: o "Mais" que guarda o que se usa pouco, sem esconder.
final ComponentDoc disclosureDoc = ComponentDoc(
  name: 'Expansível',
  api: 'CajuiDisclosure',
  summary:
      'Um "Mais" que abre e fecha: as opções de menos uso ficam guardadas, '
      'mas a um toque, sem sumir da tela. A seta gira ao abrir.',
  exampleWidth: 360,
  example: (_) => CajuiDisclosure(title: 'Mais', children: _lessUsed()),
  useWhen: const [
    'Para as opções de menos uso de uma tela, abaixo das principais.',
    'Para um detalhe que só parte das pessoas quer ver, como as parcelas de uma compra.',
  ],
  avoidWhen: const [
    'Para o que a pessoa usa todo dia: deixe à vista, numa linha de lista (CajuiListRow).',
    'Para avisar de algo importante: use o aviso (CajuiNotice), que não fica escondido.',
    'Para trocar de destino: use a barra de navegação (CajuiNavBar).',
  ],
  variants: [
    (
      label: 'Fechado (padrão no app)',
      api: 'initiallyOpen: false',
      builder: (_) => CajuiDisclosure(title: 'Mais', children: _lessUsed()),
    ),
    (
      label: 'Aberto ao nascer',
      api: 'initiallyOpen: true',
      builder: (_) => CajuiDisclosure(
        title: 'Mais',
        initiallyOpen: true,
        children: _lessUsed(),
      ),
    ),
  ],
  states: [
    (
      label: 'Aberto, com a seta para baixo',
      api: 'initiallyOpen: true',
      builder: (_) => const CajuiDisclosure(
        title: 'Parcelas da compra',
        initiallyOpen: true,
        children: [
          CajuiListRow(title: '1 de 3', trailing: CajuiAmountText(12990)),
          CajuiListRow(title: '2 de 3', trailing: CajuiAmountText(12990)),
        ],
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O nome do que está guardado: "Mais", "Parcelas da compra".',
    ),
    (
      name: 'children',
      type: 'List<Widget>',
      byDefault: null,
      meaning: 'O que aparece aberto, logo abaixo do título.',
    ),
    (
      name: 'initiallyOpen',
      type: 'bool',
      byDefault: 'false',
      meaning:
          'Se nasce aberto. No app o "Mais" nasce fechado; a gallery o abre '
          'para mostrar o conteúdo.',
    ),
  ],
  code: '''
CajuiDisclosure(
  title: 'Mais',
  children: [
    CajuiListRow(
      title: 'Exportar a planilha',
      semanticLabel: 'Exportar a planilha',
      onPressed: exportSheet,
    ),
  ],
)''',
  accessibility: const [
    'O leitor de tela ouve o título e se está aberto ou fechado.',
    'O título é um controle alcançável por Tab, e Enter ou Espaço abrem e fecham.',
    'Aberto e fechado diferem pela seta, que gira, e pelo conteúdo que aparece: não só pela cor.',
    'Fechado, o conteúdo sai da árvore: o leitor de tela não lê o que está guardado.',
    'Quem usa precisa dar um título que diga o que está guardado, e um semanticLabel a cada linha tocável dentro.',
  ],
  rules: const [
    (
      good: 'Guarde no "Mais" o que se usa uma vez por mês ou menos.',
      bad: 'Esconder no "Mais" a ação principal da tela.',
    ),
    (
      good: 'Um "Mais" por tela, no fim da lista.',
      bad: 'Vários expansíveis encaixados um dentro do outro.',
    ),
  ],
);
