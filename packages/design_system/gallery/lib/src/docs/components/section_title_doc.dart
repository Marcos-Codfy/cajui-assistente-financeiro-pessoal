import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// Um pedaço de tela com duas seções: o respiro do título só se vê entre
/// conteúdos de verdade.
Widget _sections(String first, String second) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    CajuiSectionTitle(first),
    const CajuiListRow(
      title: 'Aluguel',
      subtitle: 'Pix',
      trailing: CajuiAmountText(120000),
    ),
    CajuiSectionTitle(second),
    const CajuiListRow(
      title: 'Cartão Roxo',
      subtitle: 'Fecha dia 5',
      trailing: CajuiAmountText(89000),
    ),
  ],
);

/// O título de seção: o nome de cada parte de uma tela.
final ComponentDoc sectionTitleDoc = ComponentDoc(
  name: 'Título de seção',
  api: 'CajuiSectionTitle',
  summary:
      'O nome de uma parte da tela: "Contas fixas", "Por onde foi pago". '
      'Traz o próprio respiro, para que todas as telas separem seções do '
      'mesmo jeito.',
  exampleWidth: 380,
  example: (_) => _sections('Contas fixas', 'Faturas dos cartões'),
  useWhen: const [
    'Para separar as partes de uma tela comprida: contas fixas, faturas, vale.',
    'Para que o leitor de tela salte de seção em seção.',
  ],
  avoidWhen: const [
    'Para o título da tela inteira: ele vem da própria tela (CajuiScreen).',
    'Para o rótulo de um número: use o label do cartão de número (CajuiStatCard).',
    'Para um grupo que abre e fecha: use o "Mais" (CajuiDisclosure).',
  ],
  variants: [
    (
      label: 'Sozinho',
      api: "CajuiSectionTitle('Por onde foi pago')",
      builder: (_) => const CajuiSectionTitle('Por onde foi pago'),
    ),
  ],
  states: [
    (
      label: 'Entre duas seções, com o respiro de seção acima',
      api: 'CajuiSectionTitle(a) · linhas · CajuiSectionTitle(b)',
      builder: (_) => _sections('Dinheiro', 'Vale alimentação'),
    ),
  ],
  props: const [
    (
      name: 'text',
      type: 'String',
      byDefault: null,
      meaning: 'O nome da seção, curto e sem ponto final.',
    ),
  ],
  code: '''
CajuiSectionTitle('Contas fixas'),
for (final bill in bills) BillRow(bill),''',
  accessibility: const [
    'É anunciado como cabeçalho, e o leitor de tela navega pelas seções por ele.',
    'Quem usa escreve um nome que se entende fora da tela: "Faturas dos cartões", e não "Outros".',
  ],
  rules: const [
    (
      good: 'Seções separadas por moeda: "Dinheiro" e "Vale alimentação".',
      bad: 'Uma seção "Total" que junta o vale ao dinheiro.',
    ),
    (
      good: 'Usar o título com o respiro que ele já traz.',
      bad: 'Pôr espaço extra em volta do título: duas telas passam a separar seções de jeitos diferentes.',
    ),
  ],
);
