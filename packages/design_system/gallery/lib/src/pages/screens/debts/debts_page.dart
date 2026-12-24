import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/debts/debt_detail.dart';
import 'package:gallery/src/pages/screens/debts/debt_form.dart';
import 'package:gallery/src/pages/screens/debts/debt_sample.dart';
import 'package:gallery/src/pages/screens/debts/debts_blocks.dart';
import 'package:gallery/src/pages/screens/shared/common_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/form_actions.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// As dívidas, nos estados que o app mostra: a lista "Minhas dívidas", a
/// dívida por inteiro e o cadastro.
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
      'O que se paga em mais de um mês e quando acaba: as parcelas pagas à '
      'parte, com quantas já foram, e as que vêm dentro dos cartões, só para '
      'acompanhar.';

  static const _screenTitle = 'Minhas dívidas';
  static const _overline = 'O que você paga em mais de um mês';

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
    ..._lists(),
    ..._details(),
    ..._forms(),
  ];

  static List<ScreenVariant> _lists() => [
    _list(
      'Com dívidas',
      'RN-540: o destaque é quando a pessoa fica livre. A parcela que já vem '
          'na fatura aparece à parte, para não ser contada duas vezes.',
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
      'RN-510 e RN-533: marcar a parcela do mês avança o anel e diminui o que '
          'falta. "Terminar antes" só mostra o valor que muda o prazo.',
      DebtSample.loan,
    ),
    _detail(
      'Dívida quitada',
      'A quitada fica no histórico, com o anel inteiro e sem parcela a pagar.',
      DebtSample.phone,
    ),
  ];

  /// Cadastrar, corrigir e apagar.
  static List<ScreenVariant> _forms() => [
    _form(
      'Cadastrar dívida',
      'Dívida antiga também entra: basta dizer quantas já foram pagas. A '
          'prévia mostra quanto falta e em que mês termina.',
      const DebtForm(),
      ready: false,
    ),
    _form(
      'Corrigir dívida',
      'Aberta pelo lápis do detalhe. Apagar volta para a lista e deixa '
          'desfazer.',
      const DebtForm(debt: DebtSample.loan),
    ),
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

  static ScreenVariant _detail(String label, String note, DebtSample debt) =>
      ScreenVariant(
        label: label,
        note: note,
        builder: (context) => CajuiScreen(
          title: debt.creditor,
          overline: debt.kind,
          onBack: DemoNav.pop(context),
          trailing: CajuiIconButton(
            icon: CajuiIconData.pencil,
            semanticLabel: 'Corrigir dívida',
            onPressed: DemoNav.to(context, DemoRoute.editDebt),
          ),
          children: [DebtDetail(debt)],
        ),
      );

  static ScreenVariant _form(
    String label,
    String note,
    Widget form, {
    bool ready = true,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: label,
      onBack: DemoNav.pop(context),
      footer: FormActions.save(ready: ready),
      children: [form],
    ),
  );
}
