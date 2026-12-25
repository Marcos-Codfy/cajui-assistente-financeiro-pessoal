import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/assistant_failures.dart';
import 'package:gallery/src/pages/screens/assistant/chat_bubble.dart';
import 'package:gallery/src/pages/screens/assistant/juju_answer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_composer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_failure.dart';
import 'package:gallery/src/pages/screens/assistant/juju_proposal.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/assistant/juju_stopped.dart';
import 'package:gallery/src/pages/screens/assistant/juju_undo_row.dart';
import 'package:gallery/src/pages/screens/assistant/live_card_variants.dart';
import 'package:gallery/src/pages/screens/assistant/statement_variants.dart';
import 'package:gallery/src/pages/screens/assistant/voice_talk_variants.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/shared/app_tabs.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// A Juju, nos estados que o app tem, e o extrato conferido com ela.
///
/// A tela do app tem um estado só — a conversa —, e o que muda é o que há
/// nela: nada ainda, a resposta chegando, a falha. Quando a IA não está
/// disponível, o aviso fica dentro da conversa e diz por quê.
class AssistantPage extends StatelessWidget {
  /// Cria a página da Juju, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu.
  static const title = 'Juju, a assistente';

  /// O papel da tela no app.
  static const lead =
      'A tela principal do app: diga o que gastou e ela lança; pergunte '
      'e ela responde com os números do mês na mão. Recebe só totais e '
      'categorias, e responde sem julgar o gasto de ninguém.';

  static const String _juju = JujuScreen.speaker;
  static const _spoken = 'Gastei 35 no mercado';
  static const _question = 'Dá para jantar fora no sábado?';
  static const _left = 'Quanto eu tenho agora?';
  static const _where = 'Para onde foi o dinheiro deste mês?';
  static const _bills = 'O que falta pagar?';
  static const _paid = 'Paguei Internet';

  @override
  Widget build(BuildContext context) {
    return ScreenStatePage(
      title: title,
      lead: lead,
      variants: variants(),
      initialIndex: initialIndex,
    );
  }

  /// Os estados, na ordem do seletor. Ficam fora do `build` para que a
  /// vitrine de estados mostre exatamente os mesmos, lado a lado.
  static List<ScreenVariant> variants() => [
    ..._chat(),
    // A conversa por voz é tela cheia, sem as abas.
    ...VoiceTalkVariants.all(),
  ];

  static List<ScreenVariant> _chat() => AppTabs.wrap([
    _conversation(),
    _askingBack(),
    _proposing(),
    _deleting(),
    ...LiveCardVariants.all(),
    _firstTalk(),
    _answering(),
    _arriving(),
    _stopped(),
    _failed('IA fora do ar', 'E-AI-01', AssistantFailures.aiDown),
    _failed('Muitas perguntas', 'E-AI-02', AssistantFailures.rateLimited),
    _failed('Tokens esgotados', 'E-AI-03', AssistantFailures.outOfTokens),
    _failed('Sem rede', 'E-NET-01', AssistantFailures.offline),
    _readOnly(),
    ...StatementVariants.all(),
  ], selected: AppTabs.chat);

  static ScreenVariant _variant(
    String label,
    String note,
    List<Widget> children, {
    bool answering = false,
    bool readOnly = false,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (_) => JujuScreen(
      readOnly: readOnly,
      footer: JujuComposer(answering: answering),
      children: children,
    ),
  );

  /// As sugestões, em chips: na primeira conversa, e depois da última
  /// resposta de verdade.
  static Widget _chips(List<String> suggestions) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final suggestion in suggestions)
        CajuiChip(label: suggestion, selected: false, onSelected: (_) {}),
    ],
  );

  static String _brl(int cents) => BrlFormatter.format(cents);

  static ScreenVariant _conversation() => _variant(
    'Com conversa',
    'ADR-021: ela lança e mostra o "Desfazer", que vira "Desfeito" depois '
        'do toque. A resposta com valor leva ao Meu mês, e as sugestões '
        'acompanham o assunto sem repetir pergunta.',
    [
      const ChatBubble(_spoken, fromUser: true),
      JujuAnswer(
        'Lancei ${_brl(3500)} em Mercado, hoje.',
        done: 'Mercado · ${_brl(3500)}',
      ),
      const ChatBubble(_question, fromUser: true),
      JujuAnswer(
        'Dá. O saldo é ${_brl(HomeNumbers.balance)} e faltam '
        '${_brl(HomeNumbers.toPay)} em contas. Pagando tudo e jantando por '
        '${_brl(9000)}, você fecha com ${_brl(HomeNumbers.afterBills - 9000)}.',
        link: 'Ver no Meu mês',
      ),
      _chips(const [_paid, _left, _where]),
    ],
  );

  static ScreenVariant _askingBack() => _variant(
    'Pergunta de volta',
    'Resposta que pede confirmação ganha "Pode" e "Não", e só a última. '
        'Pergunta aberta, como "Qual das duas contas?", fica sem botão.',
    [
      const ChatBubble(_paid, fromUser: true),
      JujuAnswer(
        'Achei a conta Internet, de ${_brl(9990)}, que vence no dia 15. '
        'Marco como paga?',
        confirms: true,
      ),
      _chips(const [_left, _where, _bills]),
    ],
  );

  static ScreenVariant _proposing() => _variant(
    'Confirmar antes de guardar',
    'Compra parcelada mexe em vários meses, então ela mostra o que entendeu '
        'e espera. Só "Guardar" grava; "Corrigir" não grava nada.',
    const [
      ChatBubble(
        'Comprei um celular em 10 vezes de 120 no cartão roxo',
        fromUser: true,
      ),
      JujuProposal(
        title: 'Entendi assim',
        rows: [
          (label: 'Compra', value: 'Celular'),
          (label: 'Cartão', value: 'Cartão roxo'),
          (label: 'Parcela', value: r'1 de 10 · R$ 120,00'),
          (label: 'Termina em', value: 'agosto de 2027'),
        ],
        confirmLabel: 'Guardar',
        saved: (
          answer: 'Guardei. A primeira parcela já está na próxima fatura.',
          done: 'Celular · Cartão roxo',
        ),
      ),
    ],
  );

  static ScreenVariant _deleting() => _variant(
    'Confirmar antes de apagar',
    'Apagar usa o mesmo cartão, com o botão na cor de apagar. Depois, ainda '
        'dá para desfazer.',
    const [
      ChatBubble('Apaga a geladeira do cartão', fromUser: true),
      JujuProposal(
        title: 'Vou apagar esta parcela',
        rows: [
          (label: 'Compra', value: 'Geladeira'),
          (label: 'Cartão', value: 'Cartão roxo'),
          (label: 'Parcela', value: r'4 de 10 · R$ 150,00'),
        ],
        confirmLabel: 'Apagar',
        isDestructive: true,
        saved: (
          answer: 'Apaguei. As parcelas saíram da próxima fatura em diante.',
          done: 'Geladeira · Cartão roxo',
        ),
      ),
    ],
  );

  static ScreenVariant _firstTalk() => _variant(
    'Primeira conversa',
    'Nada de campo vazio: a apresentação e três sugestões do mês. Com conta '
        'em aberto, elas começam por ela.',
    [
      const CajuiEmptyState(
        title: 'Oi, eu sou a Juju',
        message:
            'Diga o que gastou e eu lanço. Pergunte, e eu respondo com os '
            'seus números na mão.',
      ),
      const SizedBox(height: CajuiSpacing.lg),
      _chips(const [_bills, _paid, _left]),
    ],
  );

  static ScreenVariant _answering() => _variant(
    'Respondendo',
    'Três pontos respirando, não girando. O campo continua livre, e o '
        'microfone vira o botão de parar.',
    const [
      ChatBubble(_question, fromUser: true),
      ChatBubble('', thinking: true, speaker: _juju),
    ],
    answering: true,
  );

  static ScreenVariant _arriving() => _variant(
    'Resposta chegando',
    'RN-946: cada frase aparece assim que é conferida. O leitor de tela só '
        'anuncia a resposta quando ela está inteira.',
    [
      const ChatBubble(_left, fromUser: true),
      ChatBubble(
        'Você tem ${_brl(HomeNumbers.balance)} na conta hoje.',
        streamed: true,
        arriving: true,
        speaker: _juju,
      ),
    ],
    answering: true,
  );

  static ScreenVariant _stopped() => _variant(
    'Resposta interrompida',
    'Parar deixa o que já tinha chegado. O que ela já tinha lançado continua '
        'lançado, com o "Desfazer".',
    [
      const ChatBubble(_spoken, fromUser: true),
      const JujuStopped(),
      JujuUndoRow('Mercado · ${_brl(3500)}'),
    ],
  );

  /// A falha logo abaixo da frase. Um gasto dito ainda pode ser lançado
  /// pela conferência, que funciona sem a IA (RN-1091).
  static ScreenVariant _failed(String label, String code, JujuFailure notice) =>
      _variant(
        label,
        '$code: o texto do catálogo de erros, inteiro, no contexto do '
        'assistente.',
        [const ChatBubble(_spoken, fromUser: true), notice],
      );

  static ScreenVariant _readOnly() => _variant(
    'Consulta pela web',
    'ADR-013: no computador ela responde, mas não lança. Sem câmera nem '
        'galeria no alto, e sem "Desfazer".',
    [
      const ChatBubble('Lança um almoço de 32 reais no Pix.', fromUser: true),
      const JujuAnswer(
        'No computador eu só consulto. Para lançar, use o app no celular — '
        'dá para digitar ou compartilhar o comprovante.',
      ),
      _chips(const [_paid, _left, _where]),
    ],
    readOnly: true,
  );
}
