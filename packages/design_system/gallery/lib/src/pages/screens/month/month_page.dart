import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/history_variants.dart';
import 'package:gallery/src/pages/screens/month/month_blocks.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/month/my_bills_variants.dart';
import 'package:gallery/src/pages/screens/month/voucher_income_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O Meu mês, nos estados que o app mostra: a aba da planilha do dono, com
/// o que entra, o que sai em cada grupo e se o mês fecha.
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
      'A conta do mês por inteiro, como na planilha: o que entra, o que sai '
      'em cada grupo — o previsto, o gasto e o que conta — e se sobra ou '
      'falta. Os números são os mesmos do Painel. Daqui abrem Minhas contas, '
      'o salário, o vale, o "Recebi" e o Mês a mês.';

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
    _month(
      'Com dados',
      'RN-1005: em cada categoria conta o maior entre o previsto e o gasto. '
          'O vale cobre o mercado e nunca se soma ao dinheiro (RN-111).',
      MonthSample.october,
    ),
    short(),
    _month(
      'Sem plano',
      'RN-1050: sem renda cadastrada não há sobra a dizer, e o já gasto '
          'fica sem proporção (RN-604).',
      MonthSample.noPlan,
    ),
    _loading(),
    ...MyBillsVariants.all(),
    ...VoucherIncomeVariants.all(),
    ...HistoryVariants.all(),
  ];

  /// O mês que não fecha. É público porque a página da cor da falta mostra
  /// exatamente esta tela, nas duas versões.
  static ScreenVariant short() => _month(
    'Mês que não fecha',
    'RN-1060: a falta entra sem alarme, e a frase diz o que fazer com ela: '
        'é a meta de corte do mês.',
    MonthSample.tight,
  );

  static ScreenVariant _month(String label, String note, MonthSample sample) =>
      ScreenVariant(
        label: label,
        note: note,
        builder: (context) => CajuiScreen(
          title: title,
          overline: 'outubro de 2026',
          onBack: DemoNav.pop(context),
          depth: true,
          footer: _export,
          children: MonthBlocks.of(sample),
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
