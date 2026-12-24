import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

void _ignore(String _) {}

/// As falas se alinham à esquerda ou à direita da largura que recebem;
/// numa largura de celular, o lado de cada uma fica claro.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

const String _answer =
    r'Em novembro saíram R$ 2.340,50. Mercado foi o maior grupo, com '
    r'R$ 812,30.';

/// A conversa curta do exemplo: a pergunta, a resposta e o pedido de
/// confirmação, na ordem em que aparecem no app.
Widget _conversation() => const Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    CajuiChatBubble('Quanto gastei este mês?', fromUser: true),
    CajuiChatBubble(_answer, speaker: 'Juju'),
    CajuiChatPrompt(
      'Achei estas compras no extrato. Lanço as duas?',
      speaker: 'Juju',
      rows: [
        (label: 'Mercado Bom Preço', value: r'R$ 86,40'),
        (label: 'Farmácia', value: r'R$ 32,90'),
      ],
      actions: [
        (label: 'Lançar as duas', onPressed: _nothing, primary: true),
        (label: 'Revisar', onPressed: _nothing, primary: false),
      ],
    ),
  ],
);

/// A fala da conversa: o balão comum e o que pede resposta.
final ComponentDoc chatDoc = ComponentDoc(
  name: 'Fala da conversa',
  api: 'CajuiChatBubble',
  summary:
      'Uma fala da conversa com a Juju. O balão comum (CajuiChatBubble) '
      'mostra o que foi dito; o que pede resposta (CajuiChatPrompt) traz uma '
      'lista curta e os botões ou opções embaixo.',
  exampleWidth: 360,
  example: (_) => _conversation(),
  useWhen: const [
    'Na tela da Juju, uma fala por mensagem, da mais antiga à mais nova.',
    'CajuiChatPrompt quando a fala espera uma decisão: lançar, corrigir, escolher.',
  ],
  avoidWhen: const [
    'Para um aviso do app fora da conversa: use o aviso (CajuiNotice).',
    'Para confirmar um cadastro com vários dados: use o cartão de confirmação (CajuiProposalCard).',
    'Para pôr botões dentro do CajuiChatBubble: ele é lido inteiro e esconderia os botões do leitor de tela; use o CajuiChatPrompt.',
  ],
  variants: [
    (
      label: 'De quem pergunta',
      api: 'fromUser: true',
      builder: (_) => _sized(
        const CajuiChatBubble('Paguei a luz hoje, 187,40', fromUser: true),
      ),
    ),
    (
      label: 'Da Juju',
      api: "speaker: 'Juju'",
      builder: (_) => _sized(const CajuiChatBubble(_answer, speaker: 'Juju')),
    ),
    (
      label: 'Pedido com opções',
      api: 'CajuiChatPrompt(options: …)',
      builder: (_) => _sized(
        const CajuiChatPrompt(
          'Em qual categoria entra?',
          speaker: 'Juju',
          options: ['Mercado', 'Casa', 'Lazer'],
          onOption: _ignore,
        ),
      ),
    ),
    (
      label: 'Lista com o que ficou de fora',
      api: "more: 'e mais 9'",
      builder: (_) => _sized(
        const CajuiChatPrompt(
          'Estas são as compras do bloco.',
          speaker: 'Juju',
          rows: [
            (label: 'Padaria', value: r'R$ 14,50'),
            (label: 'Posto', value: r'R$ 150,00'),
          ],
          more: 'e mais 9',
        ),
      ),
    ),
  ],
  states: [
    (
      label: 'Pensando',
      api: 'thinking: true',
      builder: (_) =>
          _sized(const CajuiChatBubble('', thinking: true, speaker: 'Juju')),
    ),
    (
      label: 'Chegando palavra por palavra',
      api: 'streamed: true',
      builder: (_) => _sized(
        const CajuiChatBubble(_answer, streamed: true, speaker: 'Juju'),
      ),
    ),
    (
      label: 'Ainda chegando da rede',
      api: 'streamed: true, arriving: true',
      builder: (_) => _sized(
        const CajuiChatBubble(
          'Em novembro saíram',
          streamed: true,
          arriving: true,
          speaker: 'Juju',
        ),
      ),
    ),
    (
      label: 'Já respondido, sem botões',
      api: 'actions: []',
      builder: (_) => _sized(
        const CajuiChatPrompt('Lancei as duas compras.', speaker: 'Juju'),
      ),
    ),
  ],
  props: const [
    (
      name: 'text',
      type: 'String',
      byDefault: null,
      meaning: 'O que foi dito. Na fala da Juju, os valores em reais saem em destaque.',
    ),
    (
      name: 'fromUser',
      type: 'bool',
      byDefault: 'false',
      meaning: 'A fala é de quem usa o app: vai à direita, na cor de ação.',
    ),
    (
      name: 'thinking',
      type: 'bool',
      byDefault: 'false',
      meaning: 'A Juju ainda está respondendo: três pontos no lugar do texto.',
    ),
    (
      name: 'streamed',
      type: 'bool',
      byDefault: 'false',
      meaning: 'A resposta aparece palavra por palavra. Só na resposta que acabou de chegar.',
    ),
    (
      name: 'arriving',
      type: 'bool',
      byDefault: 'false',
      meaning: 'O texto ainda vai crescer: o leitor de tela espera a resposta inteira para ler.',
    ),
    (
      name: 'speaker',
      type: 'String',
      byDefault: "'Cajui'",
      meaning: 'O nome que o leitor de tela diz antes da fala.',
    ),
    (
      name: 'CajuiChatPrompt.rows',
      type: 'List<CajuiPromptRow>',
      byDefault: 'const []',
      meaning: 'A lista curta: nome e valor já escritos; o nome encolhe, o valor nunca.',
    ),
    (
      name: 'CajuiChatPrompt.more',
      type: 'String?',
      byDefault: null,
      meaning: 'O que ficou de fora da lista: "e mais 9".',
    ),
    (
      name: 'CajuiChatPrompt.actions',
      type: 'List<CajuiPromptAction>',
      byDefault: 'const []',
      meaning: 'Os botões de resposta; primary: true no caminho esperado. Vazio depois de respondida.',
    ),
    (
      name: 'CajuiChatPrompt.options',
      type: 'List<String>',
      byDefault: 'const []',
      meaning: 'As opções em chips, para uma escolha só.',
    ),
    (
      name: 'CajuiChatPrompt.onOption',
      type: 'ValueChanged<String>?',
      byDefault: null,
      meaning: 'Recebe a opção tocada. Nulo desabilita os chips.',
    ),
  ],
  code: '''
for (final message in conversation)
  if (message.choices.isEmpty)
    CajuiChatBubble(
      message.text,
      fromUser: message.fromUser,
      streamed: message.isNew,
      speaker: 'Juju',
    )
  else
    CajuiChatPrompt(
      message.text,
      speaker: 'Juju',
      options: message.choices,
      onOption: viewModel.choose,
    ),''',
  accessibility: const [
    'Quem fala se distingue pelo lado, pela cor e pelo nome lido: "Você:" ou "Juju:".',
    'A fala da Juju é região viva e é anunciada uma vez, inteira, mesmo chegando aos poucos.',
    'Pensando, o balão diz "Juju está respondendo" em vez de um nome vazio.',
    'No CajuiChatPrompt, os botões e as opções ficam fora do balão, cada um com o próprio nome.',
    'Quem usa precisa esvaziar actions depois da resposta, para ninguém responder duas vezes.',
  ],
  rules: const [
    (
      good: 'Use streamed só na resposta nova; o histórico reaberto aparece pronto.',
      bad: 'Reanimar palavra por palavra todas as falas cada vez que a conversa abre.',
    ),
    (
      good: r'Escreva os valores por extenso na fala: "R$ 812,30".',
      bad: 'Falar "seu gasto estourou" ou usar exclamação na resposta.',
    ),
  ],
);
