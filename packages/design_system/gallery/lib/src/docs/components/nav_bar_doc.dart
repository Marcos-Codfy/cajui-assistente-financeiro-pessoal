import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _went(int _) {}

const _home = CajuiNavDestination(icon: CajuiIconData.wallet, label: 'Painel');
const _statement = CajuiNavDestination(
  icon: CajuiIconData.receipt,
  label: 'Extrato',
);
const _month = CajuiNavDestination(icon: CajuiIconData.chart, label: 'Meu mês');
const _juju = CajuiNavDestination(icon: CajuiIconData.chat, label: 'Juju');

/// A barra que troca de destino ao toque, como no app.
class _LiveNavBar extends StatefulWidget {
  const new();

  @override
  State<_LiveNavBar> createState() => _LiveNavBarState();
}

class _LiveNavBarState extends State<_LiveNavBar> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return CajuiNavBar(
      destinations: const [_home, _statement, _month, _juju],
      selectedIndex: _index,
      onSelected: (index) => setState(() => _index = index),
    );
  }
}

/// A barra de navegação: os destinos principais do app, no pé da tela.
final ComponentDoc navBarDoc = ComponentDoc(
  name: 'Barra de navegação',
  api: 'CajuiNavBar',
  summary:
      'Os destinos principais do app no pé da tela, onde o polegar alcança: '
      'de dois a cinco, cada um com ícone e nome à vista. Cada destino é um '
      'CajuiNavDestination.',
  exampleWidth: 400,
  example: (_) => const _LiveNavBar(),
  useWhen: const [
    'Para os destinos de primeiro nível, que a pessoa visita todo dia.',
    'Uma vez por tela, presa ao pé, fora da área que rola.',
  ],
  avoidWhen: const [
    'Para trocar de visão dentro de uma mesma tela: use os chips (CajuiChip).',
    'Para mais de cinco destinos: guarde os de menos uso no "Mais" (CajuiDisclosure) de uma tela.',
    'Para ir a uma tela de detalhe: use a linha de lista com seta (CajuiListRow).',
  ],
  variants: [
    (
      label: 'Dois destinos',
      api: 'destinations: [início, extrato]',
      builder: (_) => CajuiNavBar(
        destinations: const [_home, _statement],
        selectedIndex: 0,
        onSelected: _went,
      ),
    ),
    (
      label: 'Quatro destinos',
      api: 'destinations: [início, extrato, meu mês, juju]',
      builder: (_) => CajuiNavBar(
        destinations: const [_home, _statement, _month, _juju],
        selectedIndex: 2,
        onSelected: _went,
      ),
    ),
  ],
  states: [
    (
      label: 'Destino em vigor: pílula e texto mais forte',
      api: 'selectedIndex: 1',
      builder: (_) => CajuiNavBar(
        destinations: const [_home, _statement, _month],
        selectedIndex: 1,
        onSelected: _went,
      ),
    ),
  ],
  props: const [
    (
      name: 'destinations',
      type: 'List<CajuiNavDestination>',
      byDefault: null,
      meaning:
          'Os destinos, da esquerda para a direita: de dois a cinco, conferido '
          'por assert. Cada um tem icon (CajuiIconData) e label (String).',
    ),
    (
      name: 'selectedIndex',
      type: 'int',
      byDefault: null,
      meaning: 'O índice do destino em vigor.',
    ),
    (
      name: 'onSelected',
      type: 'ValueChanged<int>',
      byDefault: null,
      meaning: 'Chamado com o índice do destino tocado.',
    ),
  ],
  code: '''
CajuiNavBar(
  destinations: const [
    CajuiNavDestination(icon: CajuiIconData.wallet, label: 'Painel'),
    CajuiNavDestination(icon: CajuiIconData.receipt, label: 'Extrato'),
    CajuiNavDestination(icon: CajuiIconData.chart, label: 'Meu mês'),
  ],
  selectedIndex: tab,
  onSelected: goTo,
)''',
  accessibility: const [
    'O destino em vigor é marcado por forma (a pílula atrás do ícone) e pelo peso do texto, e não só por cor.',
    'O leitor de tela ouve o nome de cada destino e qual está selecionado.',
    'Cada destino tem nome à vista; nome longo termina em reticências, sem quebrar a barra.',
    'A barra respeita a área segura do aparelho, longe da barra de gestos.',
    'Quem usa precisa manter de dois a cinco destinos, com nomes curtos e distintos.',
  ],
  rules: const [
    (
      good: 'Nomes de uma ou duas palavras: "Extrato", "Meu mês".',
      bad: 'Só o ícone, sem nome, obrigando a adivinhar o destino.',
    ),
    (
      good: 'Mantenha a ordem dos destinos igual em todas as telas.',
      bad: 'Esconder ou trocar destinos de lugar conforme a tela.',
    ),
  ],
);
