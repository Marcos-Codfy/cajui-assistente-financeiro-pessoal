import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/history_variants.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/month/month_view.dart';
import 'package:gallery/src/pages/screens/month/my_bills_variants.dart';
import 'package:gallery/src/pages/screens/month/voucher_income_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O Meu mês, nos estados que o app mostra: para onde foi o dinheiro e a
/// conta do mês.
class MonthPage extends StatelessWidget {
  /// Cria a página do Meu mês, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu e o do alto da tela no app.
  static const title = 'Meu mês';

  /// O papel da tela no app.
  static const lead =
      'Só o que aconteceu, em duas partes: para onde foi o dinheiro, num '
      'anel em que cada fatia se abre, e a conta, com o que entrou, o que '
      'saiu e o saldo. O previsto fica à parte e nunca é somado.';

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
    ..._main(),
    short(),
    ..._little(),
    _loading(),
    ...MyBillsVariants.all(),
    ...VoucherIncomeVariants.all(),
    ...HistoryVariants.all(),
  ];

  /// O mês andando: as duas partes e a fatia aberta.
  static List<ScreenVariant> _main() => [
    _month(
      'Com dados',
      'Abre em "Para onde foi". Tocar uma fatia a destaca e mostra o que ela '
          'tem; o saldo é a última. Conta em aberto não entra no anel.',
      const MonthView(MonthSample.october),
    ),
    _month(
      'Fatia aberta',
      'O meio do anel passa a dizer o nome, a parte e o valor da fatia. '
          'Tocar de novo volta ao total.',
      const MonthView(MonthSample.october, selected: MonthGroup.variable),
    ),
    _month(
      'A conta',
      'RN-1138: o que entrou, o que saiu e o saldo, linha por linha. O que '
          'falta pagar vem depois, porque ainda não saiu do saldo. O vale '
          'nunca se soma ao dinheiro (RN-111).',
      const MonthView(MonthSample.october, startsOnStatement: true),
    ),
  ];

  /// O mês com pouco ou nada dentro.
  static List<ScreenVariant> _little() => [
    _month(
      'Sem plano',
      'RN-1050: sem contas cadastradas, só o que já foi gasto. Sem nada '
          'entrando, a porcentagem é do que saiu.',
      const MonthView(MonthSample.noPlan),
    ),
    _month(
      'Nada saiu ainda',
      'O primeiro dia do mês não é erro: a tela diz quando o anel aparece.',
      const MonthView(MonthSample.fresh),
    ),
  ];

  /// O mês que não fecha. É público porque a página da cor da falta mostra
  /// exatamente esta tela, nas duas versões.
  static ScreenVariant short() => _month(
    'Saiu mais do que entrou',
    'RN-1060: o saldo negativo entra sem alarme, na cor de falta.',
    const MonthView(MonthSample.tight, startsOnStatement: true),
  );

  static ScreenVariant _month(String label, String note, Widget view) =>
      ScreenVariant(
        label: label,
        note: note,
        builder: (context) => CajuiScreen(
          title: title,
          overline: 'outubro de 2026',
          onBack: DemoNav.pop(context),
          depth: true,
          footer: _export,
          children: [view],
        ),
      );

  /// Levar o mês para planilha (RN-1090): os números nunca ficam presos no
  /// app.
  static Widget get _export => CajuiButton(
    label: 'Levar para planilha',
    icon: CajuiIconData.share,
    variant: CajuiButtonVariant.secondary,
    expand: true,
    onPressed: () {},
  );

  static ScreenVariant _loading() => ScreenVariant(
    label: 'Carregando',
    note: 'O título já no lugar e um esqueleto só, do tamanho do mês.',
    builder: (context) => CajuiScreen(
      title: title,
      onBack: DemoNav.pop(context),
      children: const [CajuiSkeleton(height: 240)],
    ),
  );
}
