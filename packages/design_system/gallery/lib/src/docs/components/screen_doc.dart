import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// A tela ocupa o aparelho inteiro; aqui vai numa caixa do tamanho de um
/// celular baixo, para caber na página e ainda rolar por dentro.
Widget _phone(Widget child) => SizedBox(width: 340, height: 420, child: child);

const List<Widget> _bills = [
  CajuiListRow(
    title: 'Aluguel',
    subtitle: 'vence dia 10',
    trailing: CajuiAmountText(145000),
  ),
  CajuiListRow(
    title: 'Internet',
    subtitle: 'vence dia 15',
    trailing: CajuiAmountText(9990),
  ),
  CajuiListRow(
    title: 'Luz',
    subtitle: 'vence dia 20',
    trailing: CajuiAmountText(18740),
  ),
  CajuiSectionTitle('Assinaturas'),
  CajuiListRow(
    title: 'Música',
    subtitle: 'todo dia 5',
    trailing: CajuiAmountText(2190),
  ),
];

Widget _screen({bool back = false, bool foot = false}) => CajuiScreen(
  title: 'Contas fixas',
  overline: 'Novembro',
  onBack: back ? _nothing : null,
  footer: foot
      ? const CajuiButton(
          label: 'Cadastrar conta',
          expand: true,
          onPressed: _nothing,
        )
      : null,
  children: _bills,
);

/// A tela que se atualiza ao puxar do topo, dizendo quantas vezes já
/// atualizou: sem a contagem, não daria para ver que o puxão funcionou.
class _PullDemo extends StatefulWidget {
  const new();

  @override
  State<_PullDemo> createState() => _PullDemoState();
}

class _PullDemoState extends State<_PullDemo> {
  int _times = 0;

  Future<void> _refresh() async {
    await Future<void>.delayed(CajuiDurations.slowest);
    if (mounted) setState(() => _times++);
  }

  @override
  Widget build(BuildContext context) => CajuiPullToRefresh(
    onRefresh: _refresh,
    child: CajuiScreen(
      title: 'Início',
      overline: switch (_times) {
        0 => 'Puxe do topo',
        1 => 'Atualizado 1 vez',
        _ => 'Atualizado $_times vezes',
      },
      children: _bills,
    ),
  );
}

/// A tela: o esqueleto de toda página do app.
final ComponentDoc screenDoc = ComponentDoc(
  name: 'Tela',
  api: 'CajuiScreen',
  summary:
      'O esqueleto de toda tela: título que rola junto com o conteúdo e, se '
      'houver, a ação presa ao pé, onde o polegar alcança. Com '
      'CajuiPullToRefresh, puxar do topo atualiza.',
  exampleWidth: 340,
  example: (_) => _phone(_screen(back: true, foot: true)),
  useWhen: const [
    'Em toda página do app, para título, margem e largura máxima saírem iguais.',
    'Com depth e cinematic, nas telas de painel como o Início.',
    'Com CajuiPullToRefresh por fora, nas telas que mostram dado do servidor.',
  ],
  avoidWhen: const [
    'Para uma escolha curta por cima da tela atual: use a folha (CajuiSheet).',
    'Em formulário, para ligar depth: a curva nas bordas atrapalha quem digita.',
  ],
  variants: [
    (
      label: 'Só título e conteúdo',
      api: 'CajuiScreen(title, children)',
      builder: (_) => _phone(_screen()),
    ),
    (
      label: 'Com voltar',
      api: 'onBack',
      builder: (_) => _phone(_screen(back: true)),
    ),
    (
      label: 'Com ação no pé',
      api: 'footer',
      builder: (_) => _phone(_screen(foot: true)),
    ),
  ],
  states: [
    (
      label: 'Puxar para atualizar',
      api: 'CajuiPullToRefresh(onRefresh, child)',
      builder: (_) => _phone(const _PullDemo()),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O título, anunciado como cabeçalho.',
    ),
    (
      name: 'children',
      type: 'List<Widget>',
      byDefault: null,
      meaning: 'O conteúdo, de cima para baixo, numa lista rolável.',
    ),
    (
      name: 'overline',
      type: 'String?',
      byDefault: null,
      meaning: 'A linha miúda acima do título: o mês ou o passo.',
    ),
    (
      name: 'onBack',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Se dado, mostra o botão de voltar no canto.',
    ),
    (
      name: 'trailing',
      type: 'Widget?',
      byDefault: null,
      meaning: 'Uma ação de canto, na altura do voltar.',
    ),
    (
      name: 'footer',
      type: 'Widget?',
      byDefault: null,
      meaning: 'As ações principais, presas ao pé e acima do teclado.',
    ),
    (
      name: 'controller',
      type: 'ScrollController?',
      byDefault: null,
      meaning: 'Para a tela mandar na rolagem, como a conversa que desce.',
    ),
    (
      name: 'depth',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Rolagem em profundidade: as seções curvam nas bordas.',
    ),
    (
      name: 'backdrop',
      type: 'Widget?',
      byDefault: null,
      meaning: 'Com depth, a camada de fundo, que sobe mais devagar.',
    ),
    (
      name: 'cinematic',
      type: 'bool',
      byDefault: 'false',
      meaning: 'O título e cada filho chegam da profundidade, em ordem.',
    ),
    (
      name: 'replayKey',
      type: 'Object?',
      byDefault: null,
      meaning: 'Com cinematic, a chave que roda a entrada de novo: o mês.',
    ),
    (
      name: 'CajuiPullToRefresh.onRefresh',
      type: 'Future<void> Function()',
      byDefault: null,
      meaning: 'O que atualizar. Um segundo puxão não repete o pedido.',
    ),
    (
      name: 'CajuiPullToRefresh.child',
      type: 'Widget',
      byDefault: null,
      meaning: 'A tela, com uma lista rolável dentro.',
    ),
  ],
  code: '''
CajuiPullToRefresh(
  onRefresh: viewModel.refresh,
  child: CajuiScreen(
    title: 'Contas fixas',
    overline: 'Novembro',
    onBack: router.pop,
    footer: CajuiButton(
      label: 'Cadastrar conta',
      expand: true,
      onPressed: bills.add,
    ),
    children: [for (final bill in bills) BillRow(bill)],
  ),
)''',
  accessibility: const [
    'O título é anunciado como cabeçalho, e o voltar tem o nome "Voltar".',
    'O pé sobe junto com o teclado, então o campo e a ação nunca ficam escondidos.',
    'Em janela larga, o conteúdo para em 640 de largura, para a linha não cansar a leitura.',
    'Ao atualizar, os pontos anunciam "Atualizando"; quem usa precisa oferecer também outro jeito de atualizar, porque puxar não é óbvio para todo mundo.',
  ],
  rules: const [
    (
      good: 'Ponha a ação principal no footer, onde o polegar alcança.',
      bad: 'Deixar o botão principal no fim da lista, sumindo na rolagem.',
    ),
    (
      good: 'Deixe o título rolar com o conteúdo, como a tela já faz.',
      bad: 'Montar uma barra fixa no topo, que tira linhas de dado do celular.',
    ),
  ],
);
