import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// O texto quebra pela largura que recebe; numa largura de balão, dá para
/// ver que as linhas não pulam enquanto as palavras chegam.
Widget _sized(Widget child) => SizedBox(width: 300, child: child);

const String _reply =
    r'Neste mês entraram R$ 4.200,00 e saíram R$ 3.870,50. O saldo é '
    r'R$ 329,50 até o dia 30.';

/// A resposta que pode tocar de novo: a chave nova recria o texto, e ele
/// volta a aparecer palavra por palavra, como quando a resposta chega.
class _ReplayDemo extends StatefulWidget {
  const new();

  @override
  State<_ReplayDemo> createState() => _ReplayDemoState();
}

class _ReplayDemoState extends State<_ReplayDemo> {
  int _round = 0;
  bool _done = false;

  void _again() => setState(() {
    _round++;
    _done = false;
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: CajuiSpacing.md,
    children: [
      CajuiStreamingText(
        _reply,
        key: ValueKey(_round),
        onDone: () => setState(() => _done = true),
      ),
      CajuiButton(
        label: _done ? 'Ver de novo' : 'Chegando',
        size: CajuiButtonSize.compact,
        variant: CajuiButtonVariant.secondary,
        onPressed: _done ? _again : null,
      ),
    ],
  );
}

/// O texto em fluxo: a resposta da Juju aparecendo palavra por palavra.
final ComponentDoc streamingTextDoc = ComponentDoc(
  name: 'Texto em fluxo',
  api: 'CajuiStreamingText',
  summary:
      'Um texto que aparece palavra por palavra, como quem escreve. O lugar '
      'de cada palavra já está reservado, então nada pula de linha, e os '
      'valores em reais saem em destaque.',
  exampleWidth: 300,
  example: (_) => const _ReplayDemo(),
  useWhen: const [
    'Na resposta da Juju que acabou de chegar, dentro do balão da conversa.',
    'Quando o texto cresce pelo fim, chegando aos poucos da rede: o que já apareceu fica.',
  ],
  avoidWhen: const [
    'No histórico da conversa reaberta: mostre o texto pronto, com Text ou o CajuiChatBubble sem streamed.',
    'Em títulos, valores e avisos: quem lê precisa deles de uma vez.',
    'Na conversa, prefira CajuiChatBubble(streamed: true), que já usa este texto por dentro.',
  ],
  variants: [
    (
      label: 'Estilo padrão',
      api: 'style: null',
      builder: (_) => _sized(const CajuiStreamingText(_reply)),
    ),
    (
      label: 'Estilo próprio',
      api: 'style: typography.bodyStrong',
      builder: (context) => _sized(
        CajuiStreamingText(
          r'Faltam R$ 120,00 para fechar o mês.',
          style: CajuiTheme.of(context).typography.bodyStrong,
        ),
      ),
    ),
  ],
  states: [
    (
      label: 'Chegando, com aviso no fim',
      api: 'onDone',
      builder: (_) => _sized(const _ReplayDemo()),
    ),
  ],
  props: const [
    (
      name: 'text',
      type: 'String',
      byDefault: null,
      meaning:
          'O texto inteiro. Se crescer pelo fim, só as palavras novas '
          'entram; se mudar de outro jeito, recomeça.',
    ),
    (
      name: 'style',
      type: 'TextStyle?',
      byDefault: 'corpo, na cor principal',
      meaning: 'O estilo do texto, de um token de tipografia do tema.',
    ),
    (
      name: 'onDone',
      type: 'VoidCallback?',
      byDefault: null,
      meaning:
          'Avisa quando a última palavra apareceu, ou quando o toque pulou.',
    ),
  ],
  code: '''
CajuiStreamingText(
  reply.text,
  style: theme.typography.body,
  onDone: viewModel.replyShown,
)''',
  accessibility: const [
    'O leitor de tela recebe o texto inteiro desde o começo, nunca pedaços.',
    'Um toque mostra tudo de uma vez, para quem lê mais rápido que o texto chega.',
    'A resposta inteira nunca passa de 4 segundos, e no movimento reduzido já nasce pronta.',
    'Quem usa precisa deixar o texto num lugar que o leitor anuncie, como o balão da conversa, que é região viva.',
  ],
  rules: const [
    (
      good: 'Use só na resposta nova da Juju.',
      bad: 'Animar todo texto do app palavra por palavra, deixando a leitura lenta.',
    ),
    (
      good: 'Mantenha o mesmo texto e só acrescente pelo fim enquanto a resposta chega.',
      bad: 'Trocar o texto inteiro a cada pedaço, o que faz tudo recomeçar.',
    ),
  ],
);
