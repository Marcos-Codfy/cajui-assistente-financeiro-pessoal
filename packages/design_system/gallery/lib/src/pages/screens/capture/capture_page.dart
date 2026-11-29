import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_confirm_variants.dart';
import 'package:gallery/src/pages/screens/capture/capture_error.dart';
import 'package:gallery/src/pages/screens/capture/capture_failed_screen.dart';
import 'package:gallery/src/pages/screens/capture/capture_reading_screen.dart';
import 'package:gallery/src/pages/screens/capture/income_capture_screen.dart';
import 'package:gallery/src/pages/screens/capture/not_an_expense_screen.dart';
import 'package:gallery/src/pages/screens/capture/pending_captures_screen.dart';
import 'package:gallery/src/pages/screens/capture/read_text_screen.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O comprovante, nos estados que o app tem: lendo, conferindo — a compra,
/// o dinheiro que entrou, o que não é despesa —, o que foi lido, a fila de
/// "Para conferir" e cada erro do catálogo.
///
/// O extrato não passa por aqui: no app, ele vai direto para a conversa com
/// a Juju, e a réplica dele mora lá.
class CapturePage extends StatelessWidget {
  /// Cria a página do comprovante, aberta no estado [initialIndex] — ou,
  /// sem ele, em [opening].
  const new({this.initialIndex, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int? initialIndex;

  /// O nome da tela, o mesmo do menu.
  static const title = 'Comprovante';

  /// O papel da tela no app.
  static const lead =
      'O fluxo mais importante do app: um comprovante fotografado ou '
      'compartilhado de qualquer lugar vira lançamento, e cada coisa que '
      'pode dar errado tem o seu próprio texto e a sua própria saída.';

  /// A página abre em "Confirmando", a tela mais completa do fluxo. O
  /// primeiro estado, "Lendo", é quase só os pontos, e quem chegava achava
  /// que a página estava vazia. A ordem do seletor continua a do fluxo.
  static int get opening => variants().indexWhere(
    (variant) => variant.label == CaptureConfirmVariants.confirming,
  );

  @override
  Widget build(BuildContext context) {
    return ScreenStatePage(
      title: title,
      lead: lead,
      variants: variants(),
      initialIndex: initialIndex ?? opening,
    );
  }

  /// Os estados, na ordem do fluxo. Ficam fora do `build` para que a
  /// vitrine de estados mostre exatamente os mesmos, lado a lado.
  static List<ScreenVariant> variants() => [
    ScreenVariant(
      label: 'Lendo',
      note:
          'A página vem do trabalho de verdade, e só aparece em PDF de mais '
          'de uma; a fila aparece no alto. Sem botão: a leitura é curta.',
      builder: (_) => const CaptureReadingScreen(page: 2, of: 4, waiting: 2),
    ),
    ...CaptureConfirmVariants.all(),
    ..._otherDocuments,
    for (final error in CaptureError.values)
      ScreenVariant(
        label: error.label,
        note:
            '${error.code}: o texto do catálogo de erros num aviso só, com '
            'as saídas dentro dele e o código embaixo.',
        builder: (_) => CaptureFailedScreen(error),
      ),
  ];

  /// O que não é compra, o que foi lido e a fila de "Para conferir".
  static final List<ScreenVariant> _otherDocuments = [
    ScreenVariant(
      label: 'Dinheiro que entrou',
      note:
          'RN-758: Pix recebido vira entrada, nunca despesa. O salário que o '
          'valor e o dia parecem ser já vem marcado.',
      builder: (_) =>
          const IncomeCaptureScreen(cents: 210000, salary: 'Ateliê Buriti'),
    ),
    ScreenVariant(
      label: 'Pagamento de fatura',
      note:
          'RN-756: pagar a fatura não é gasto. Com mais de um cartão, a '
          'pessoa diz qual, e a fatura abre na tela do cartão.',
      builder: (_) => NotAnExpenseScreen(
        cardPayment: true,
        read: 'Li ${BrlFormatter.format(128000)}, ontem. ',
        cards: const ['Cartão Pequi', 'Cartão Ipê'],
        card: 'Cartão Pequi',
      ),
    ),
    ScreenVariant(
      label: 'Entre contas suas',
      note:
          'RN-757 e RN-759: só a IA achou que era transferência entre contas '
          'da pessoa. O título vira pergunta e "É uma despesa" fica à mão.',
      builder: (_) => NotAnExpenseScreen(
        cardPayment: false,
        inDoubt: true,
        read: 'Li ${BrlFormatter.format(30000)}, hoje. ',
      ),
    ),
    ScreenVariant(
      label: 'O que foi lido',
      note:
          'RN-735: o que foi entendido, o texto do aparelho e o mesmo texto '
          'com os dados pessoais mascarados, como sairia dele.',
      builder: (_) => const ReadTextScreen(),
    ),
    ScreenVariant(
      label: 'Para conferir',
      note:
          'RN-721: no alto de Lançamentos, os comprovantes que ainda esperam '
          'um toque, com contagem. Some quando não há nenhum.',
      builder: (_) => const PendingCapturesScreen(),
    ),
  ];
}
