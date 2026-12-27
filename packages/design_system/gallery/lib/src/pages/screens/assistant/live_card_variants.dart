import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/samples/live_batch.dart';
import 'package:gallery/src/docs/samples/live_card_form.dart';
import 'package:gallery/src/pages/screens/assistant/chat_bubble.dart';
import 'package:gallery/src/pages/screens/assistant/juju_answer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_composer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/assistant/live_bills_replica.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O que a Juju desenha na conversa (25/12/2026): contas com o "Paguei",
/// cadastros que se completam com toques, o relatório e os avisos.
abstract final class LiveCardVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _bills(),
    _form(),
    _batch(),
    _report(),
    _headsUp(),
  ];

  static ScreenVariant _variant(
    String label,
    String note,
    List<Widget> children,
  ) => ScreenVariant(
    label: label,
    note: note,
    builder: (_) =>
        JujuScreen(footer: const JujuComposer(), children: children),
  );

  static ScreenVariant _bills() => _variant(
    'Contas na conversa',
    'A lista é viva: "Paguei" grava, o total desce na hora e a conta fica no '
        'lugar, já marcada.',
    const [
      ChatBubble('O que falta pagar?', fromUser: true),
      JujuAnswer('Estas são as contas em aberto.'),
      LiveBillsReplica(),
    ],
  );

  static ScreenVariant _form() => _variant(
    'Cadastro que se completa',
    'O cartão aparece desenhado, e o dia que faltou se escolhe com um toque.',
    const [
      ChatBubble('Cadastra o cartão Jabuti, fecha dia 5', fromUser: true),
      JujuAnswer('Jabuti, fecha no dia 5. Em que dia a fatura vence?'),
      LiveCardForm(name: 'Jabuti', closingDay: 5),
    ],
  );

  static ScreenVariant _batch() => _variant(
    'Vários de uma vez',
    'Uma frase, dois cartões. O que está incompleto abre sozinho, e "Guardar '
        'tudo" espera por ele.',
    const [
      ChatBubble(
        'Cadastra os cartões Arara, fecha 3 e vence 10, e Jabuti, fecha 5',
        fromUser: true,
      ),
      JujuAnswer('Arara está pronto. Em que dia vence a fatura do Jabuti?'),
      LiveBatch(),
    ],
  );

  static ScreenVariant _report() => _variant(
    'Relatório do mês',
    'Os números são calculados pelo app; dela é a leitura. A capa abre o '
        'relatório inteiro, que sai em PDF ou planilha.',
    [
      const ChatBubble('Me faz o relatório de setembro', fromUser: true),
      const JujuAnswer(
        'O mercado foi o que mais pesou, e subiu em relação a agosto. Uma '
        'lista antes de ir já ajuda.',
      ),
      CajuiReportCover(
        title: 'Relatório de setembro de 2026',
        headline: r'Entraram R$ 312,00 a mais do que saiu',
        bars: const [1, .62, .41, .3, .12],
        actionLabel: 'Abrir o relatório',
        onPressed: () {},
      ),
    ],
  );

  static ScreenVariant _headsUp() => _variant(
    'Ela avisa primeiro',
    'No máximo dois avisos ao abrir a conversa, com o botão que resolve. '
        'Dispensado, o aviso não volta.',
    [
      CajuiNotice(
        intent: CajuiNoticeIntent.info,
        what: 'A fatura de Cartão Ipê fecha amanhã.',
        meaning: 'Compra de amanhã em diante já cai na próxima.',
        primaryAction: CajuiNoticeAction(
          label: 'Ver a fatura',
          onPressed: () {},
        ),
        onDismiss: () {},
      ),
      const CajuiEmptyState(
        title: 'Oi, eu sou a Juju',
        message:
            'Diga o que gastou e eu lanço. Pergunte, e eu respondo com os '
            'seus números na mão.',
      ),
    ],
  );
}
