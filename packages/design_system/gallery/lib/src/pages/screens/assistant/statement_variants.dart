import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/juju_composer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/assistant/statement_sample.dart';
import 'package:gallery/src/pages/screens/assistant/statement_talk.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// Os estados do extrato na conversa da Juju, do arquivo abrindo à falha.
///
/// O extrato compartilhado não passa pela tela do comprovante: abre direto
/// aqui (RN-1100), e a conversa nunca fica presa — toda fala tem saída.
abstract final class StatementVariants {
  /// Na vitrine, as saídas não têm leitura para parar nem refazer.
  static void _stay() {}

  /// Os estados, na ordem do fluxo.
  static List<ScreenVariant> all() => [
    _reading(
      'Extrato: abrindo',
      'Antes de se saber quantas páginas há, a Juju diz que está abrindo, '
          'com o "Parar" à mão.',
      StatementSample.opening,
    ),
    _reading(
      'Extrato: lendo',
      'RN-1100 a RN-1102: o extrato é lido uma página por vez, com a '
          'página dita. A página vem do trabalho de verdade.',
      StatementSample.reading,
    ),
    ..._talks(),
    _failed(),
  ];

  static List<ScreenVariant> _talks() => [
    _talk(
      'Extrato pela Juju',
      'RN-1111 a RN-1115: o cartão, as parcelas, o bloco, as dúvidas uma a '
          'uma e o que já estava. Os botões respondem; nada é gravado antes '
          'de "Pode lançar".',
      const StatementTalk(),
    ),
    _talk(
      'Extrato: lançando',
      'O lote sendo gravado: a fala "Lançando…" no fim da conversa, e o '
          'campo de pergunta de volta.',
      const StatementTalk(saving: true),
    ),
    _talk(
      'Extrato lançado',
      'RN-1118 e RN-1119: o lote gravado e o "Fica assim?", com "Pronto" e '
          'o "Desfazer tudo" num toque.',
      const StatementTalk(launched: true),
    ),
  ];

  static ScreenVariant _talk(String label, String note, StatementTalk talk) =>
      ScreenVariant(label: label, note: note, builder: (_) => talk);

  static ScreenVariant _failed() => ScreenVariant(
    label: 'Extrato: falha',
    note:
        'E-NET-01: a leitura não deu, com o texto do catálogo no contexto da '
        'captura. "Tentar de novo", "Descartar" e "Fechar".',
    builder: (_) => _screen(const [
      CajuiChatPrompt(
        StatementSample.offline,
        speaker: JujuScreen.speaker,
        actions: [
          (label: 'Tentar de novo', onPressed: _stay, primary: true),
          (label: 'Descartar', onPressed: _stay, primary: false),
          (label: 'Fechar', onPressed: _stay, primary: false),
        ],
      ),
    ]),
  );

  static ScreenVariant _reading(String label, String note, String said) =>
      ScreenVariant(
        label: label,
        note: note,
        builder: (_) => _screen([
          CajuiChatPrompt(
            said,
            speaker: JujuScreen.speaker,
            actions: const [(label: 'Parar', onPressed: _stay, primary: false)],
          ),
        ]),
      );

  /// Fora da conversa aberta, o pé é o campo de pergunta de sempre.
  static Widget _screen(List<Widget> children) =>
      JujuScreen(footer: const JujuComposer(), children: children);
}
