import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/debts/debts_blocks.dart';
import 'package:gallery/src/pages/screens/shared/common_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// As dívidas, nos estados que o app mostra: a lista "Minhas dívidas" e,
/// ao tocar numa linha, a dívida por inteiro.
class DebtsPage extends StatelessWidget {
  /// Cria a página das dívidas, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu.
  static const title = 'Dívidas';

  /// O papel da tela no app.
  static const lead =
      'Só o que se paga em mais de um mês, na ordem de quitação: quanto '
      'ainda devo e quanto sai por mês. O total fica no pé, e não em '
      'destaque.';

  static const _screenTitle = 'Minhas dívidas';
  static const _overline = 'Só o que você paga em mais de um mês';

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
  static List<ScreenVariant> variants() => [..._lists(), ..._details()];

  static List<ScreenVariant> _lists() => [
    _list(
      'Com dívidas',
      'RN-540: a fila de quitação, o total no pé com as parcelas de cartão '
          'e as quitadas embaixo.',
      DebtsBlocks.list(),
    ),
    CommonVariants.loading(_screenTitle),
    CommonVariants.serverError(_screenTitle),
    CommonVariants.offline(_screenTitle, DebtsBlocks.list()),
    _list(
      'Vazia',
      'Sem dívida cadastrada. Não é erro, e a tela não comemora nem cobra: '
          'o ipê em flor só diz, em silêncio, que é boa notícia.',
      const [DebtsBlocks.none],
    ),
    _list(
      'Consulta pela web',
      'ADR-013: a web não grava, então o "Cadastrar dívida" não aparece.',
      DebtsBlocks.list(),
      register: false,
    ),
  ];

  /// A dívida aberta pela lista, em aberto e já quitada.
  static List<ScreenVariant> _details() => [
    _detail(
      'Uma dívida por inteiro',
      'RN-510 e RN-533: o saldo nominal em destaque, como está e a '
          'simulação de terminar antes, sem juros.',
      DebtsBlocks.loan,
      [
        DebtsBlocks.owedCard(
          owed: 339200,
          meter: 8 / 24,
          caption: 'No ritmo atual, quita em janeiro de 2028',
        ),
        ...DebtsBlocks.facts(perMonth: 21200, dueDay: 10, paid: 8, total: 24),
        ...DebtsBlocks.payoff(),
      ],
    ),
    _detail(
      'Dívida quitada',
      'A quitada fica no histórico, com o medidor cheio e sem "terminar '
          'antes".',
      DebtsBlocks.phone,
      _paidOff,
    ),
  ];

  /// A quitada: o medidor cheio, e nada de "terminar antes".
  static List<Widget> get _paidOff => [
    DebtsBlocks.owedCard(
      owed: 0,
      meter: 1,
      caption: 'Quitada. Fica no histórico.',
    ),
    ...DebtsBlocks.facts(perMonth: 12000, dueDay: 15, paid: 10, total: 10),
  ];

  static ScreenVariant _list(
    String label,
    String note,
    List<Widget> children, {
    bool register = true,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: _screenTitle,
      overline: _overline,
      onBack: DemoNav.pop(context),
      depth: true,
      cinematic: true,
      replayKey: label,
      footer: register ? DebtsBlocks.register : null,
      children: children,
    ),
  );

  /// A dívida aberta pela lista. A parcelada não tem botão de ação: a
  /// parcela cai sozinha a cada vencimento (RN-1030).
  static ScreenVariant _detail(
    String label,
    String note,
    String creditor,
    List<Widget> children,
  ) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: creditor,
      onBack: DemoNav.pop(context),
      children: children,
    ),
  );
}
