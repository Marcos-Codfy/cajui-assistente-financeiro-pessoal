import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/money/money_blocks.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// Meu dinheiro, nos estados que o app mostra: o saldo real, o que falta
/// pagar e o "Paguei" (ADR-034).
class MoneyPage extends StatelessWidget {
  /// Cria a página, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu e o do alto da tela no app.
  static const title = 'Meu dinheiro';

  /// O papel da tela no app.
  static const lead =
      'Quanto há na conta, o que falta pagar e quanto fica depois. Conta '
      'cadastrada não sai do saldo: ela só sai quando a pessoa toca em '
      '"Paguei".';

  @override
  Widget build(BuildContext context) => ScreenStatePage(
    title: title,
    lead: lead,
    variants: variants(),
    initialIndex: initialIndex,
  );

  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> variants() => [
    _money(
      'Com dados',
      'Quatro contas em aberto, uma vencida, e três já pagas com "Desfazer".',
      MoneySample.october,
      balance: HomeNumbers.balance,
    ),
    _money(
      'Tudo pago',
      'Sem conta em aberto, o saldo e o que fica depois são o mesmo número.',
      MoneySample.allPaid,
      balance: HomeNumbers.afterBills,
    ),
    _pay(),
    _pay(likely: true),
  ];

  static ScreenVariant _money(
    String label,
    String note,
    List<MoneyBill> bills, {
    required int balance,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: title,
      onBack: DemoNav.pop(context),
      children: MoneyBlocks.summary(context, bills, balance: balance),
    ),
  );

  /// "Paguei": o valor já vem preenchido. Com [likely], o gasto já estava
  /// lançado, e "É este" evita descontar duas vezes (RN-1135).
  static ScreenVariant _pay({bool likely = false}) => ScreenVariant(
    label: likely ? 'Paguei, já lançado' : 'Paguei',
    note: likely
        ? 'RN-1135: há um gasto parecido. "É este" marca a conta como paga '
              'sem descontar de novo.'
        : 'O valor vem o da conta; muda-se quando ela veio diferente.',
    builder: (context) => CajuiScreen(
      title: 'Paguei Internet',
      onBack: DemoNav.pop(context),
      footer: CajuiButton(
        label: 'Paguei',
        icon: CajuiIconData.check,
        expand: true,
        onPressed: DemoNav.pop(context),
      ),
      children: MoneyBlocks.payment(context, likely: likely),
    ),
  );
}
