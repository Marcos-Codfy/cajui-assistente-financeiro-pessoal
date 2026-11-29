import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// O conteúdo de exemplo: um assunto curto, como no Início.
Widget _content(String title, int cents) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [Text(title), CajuiAmountText(cents)],
);

/// O cartão: a superfície que agrupa um assunto.
final ComponentDoc cardDoc = ComponentDoc(
  name: 'Cartão',
  api: 'CajuiCard',
  summary:
      'A superfície elevada que junta um assunto: as contas do mês, o '
      'vale do mês. No tema claro a elevação vem da sombra; no escuro, de '
      'uma superfície mais clara.',
  exampleWidth: 360,
  example: (_) => CajuiCard(
    onPressed: _nothing,
    semanticLabel: r'Contas do mês, R$ 226,47',
    child: _content('Contas do mês', 22647),
  ),
  useWhen: const [
    'Para agrupar um assunto que se lê de uma vez, separado do resto da tela.',
    'Para um atalho que leva à conta por trás do que está escrito, com onPressed.',
  ],
  avoidWhen: const [
    'Para um número com rótulo e frase de apoio: use o cartão de número (CajuiStatCard).',
    'Para uma porta de destaque com ícone, no Início: use o ladrilho (CajuiTile).',
    'Para cada item de uma lista: use a linha de lista (CajuiListRow); cartão dentro de cartão pesa.',
  ],
  variants: [
    (
      label: 'Elevado',
      api: 'CajuiCard(child: ...)',
      builder: (_) => CajuiCard(child: _content('Dinheiro do mês', 184250)),
    ),
    (
      label: 'Rebaixado, para a moeda ao lado',
      api: 'sunken: true',
      builder: (_) =>
          CajuiCard(sunken: true, child: _content('Vale alimentação', 60000)),
    ),
    (
      label: 'Respiro menor',
      api: 'padding: EdgeInsets.all(CajuiSpacing.lg)',
      builder: (_) => CajuiCard(
        padding: const EdgeInsets.all(CajuiSpacing.lg),
        child: _content('Mercado', 3840),
      ),
    ),
  ],
  states: [
    (
      label: 'Estático',
      api: 'onPressed: null',
      builder: (_) => CajuiCard(child: _content('Contas fixas', 154000)),
    ),
    (
      label: 'Tocável: sobe ao passar o mouse',
      api: 'onPressed: abrir, semanticLabel: ...',
      builder: (_) => CajuiCard(
        onPressed: _nothing,
        semanticLabel: r'Fatura do cartão, R$ 890,00',
        child: _content('Fatura do cartão', 89000),
      ),
    ),
  ],
  props: const [
    (
      name: 'child',
      type: 'Widget',
      byDefault: null,
      meaning: 'O conteúdo do cartão.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Torna o cartão inteiro tocável. Nulo deixa o cartão estático.',
    ),
    (
      name: 'semanticLabel',
      type: 'String?',
      byDefault: null,
      meaning:
          'O nome do cartão para o leitor de tela. Obrigatório quando há '
          'onPressed.',
    ),
    (
      name: 'sunken',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Rebaixado: sem sombra, na cor surface.sunken.',
    ),
    (
      name: 'padding',
      type: 'EdgeInsetsGeometry',
      byDefault: 'EdgeInsets.all(CajuiSpacing.xl)',
      meaning: 'O respiro interno.',
    ),
  ],
  code: r'''
CajuiCard(
  onPressed: openWeek,
  semanticLabel: 'Contas do mês, R$ 226,47',
  child: WeekSummary(week),
)''',
  accessibility: const [
    'Tocável, o cartão vira um controle só, com o nome de semanticLabel, e não uma sequência de textos.',
    'Um assert reprova cartão tocável sem semanticLabel ainda no desenvolvimento.',
    r'Quem usa escreve o semanticLabel com o que importa: o assunto e o valor, "Contas do mês, R$ 226,47".',
    'O cartão tocável preenche o espaço que ganha, e o alvo de toque é o cartão inteiro.',
  ],
  rules: const [
    (
      good: 'Um assunto por cartão, com o vale num cartão rebaixado ao lado do dinheiro.',
      bad: 'Juntar dinheiro e vale alimentação no mesmo cartão, como uma moeda só.',
    ),
    (
      good: 'Cartão tocável quando ele leva à conta por trás do número.',
      bad: 'Cartão tocável com um botão dentro: dois alvos no mesmo lugar confundem.',
    ),
  ],
);
