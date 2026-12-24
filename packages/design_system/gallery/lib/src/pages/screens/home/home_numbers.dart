import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os números do Painel, como o app os mostra: num carrossel 3D com o saldo,
/// o que falta pagar, os gastos do mês e o vale alimentação, cada página com
/// o nome embaixo e a tela para onde leva.
///
/// O mês é outubro de alguém que recebeu R$ 3.700,00 de salário e R$ 500,00
/// de um freela. As contas fecham entre si: o saldo é o que entrou menos o
/// que saiu, e conta em aberto não mexe nele (ADR-034). O vale nunca entra
/// em soma nenhuma do dinheiro (RN-111).
abstract final class HomeNumbers {
  /// O que entrou em dinheiro: salário e freela.
  static const int income = 420000;

  /// O vale do mês.
  static const int voucher = 60000;

  /// O que ainda há no vale.
  static const int voucherBalance = 21480;

  /// O que já saiu da conta: o gasto do mês menos o que o vale pagou.
  static const int wentOut = 212300;

  /// O saldo de agora.
  static const int balance = income - wentOut;

  /// O que falta pagar: internet, streaming, a parcela e o dízimo.
  static const int toPay = 77180;

  /// O saldo quando as contas em aberto estiverem pagas: R$ 1.305,20.
  static const int afterBills = balance - toPay;

  /// No mês do conserto do carro, o que já saiu.
  static const int tightWentOut = wentOut + 240640;

  /// O que já saiu nos primeiros dias de uso, antes de haver plano.
  static const int firstSpent = 34250;

  /// O saldo de quem acabou de informar o do banco.
  static const int firstBalance = 125000;

  /// Os nomes das páginas.
  static const sheetLabels = ['Saldo', 'A pagar', 'Gastos', 'Vale'];

  /// Sem contas cadastradas e sem vale.
  static const noPlanLabels = ['Saldo', 'Gastos'];

  static String _brl(int cents) => BrlFormatter.format(cents);

  /// O cartão que [card] monta, levando a [route], como no app.
  static Widget _open(
    DemoRoute route,
    CajuiStatCard Function(VoidCallback open) card,
  ) => Builder(builder: (context) => card(DemoNav.to(context, route)));

  /// O carrossel com [pages], cada uma com o nome de [labels]. A chave
  /// guarda a página escolhida quando um aviso aparece acima, como no app.
  static Widget carousel(
    List<Widget> pages, {
    List<String> labels = sheetLabels,
    int initialPage = 0,
  }) => CajuiCoverFlow(
    key: const ValueKey('numeros-do-mes'),
    semanticLabel: 'Meu dinheiro',
    initialPage: initialPage,
    pageLabels: labels.take(pages.length).toList(),
    children: pages,
  );

  /// O mês andando, com quatro contas em aberto. [justPaid] é a conta que a
  /// pessoa acabou de marcar.
  static List<Widget> closing([int justPaid = 0]) => [
    balanceCard(wentOut: wentOut + justPaid),
    toPayCard(justPaid),
    spentCard(wentOut: wentOut + justPaid),
    voucherCard(),
  ];

  /// Tudo pago: "Falta pagar" chega a zero e faz a festa, uma vez por mês.
  static List<Widget> allPaid([int _ = 0]) => [
    balanceCard(wentOut: wentOut + toPay),
    _open(
      DemoRoute.money,
      (open) => CajuiStatCard(
        key: const ValueKey('to-pay-party'),
        label: 'Falta pagar',
        cents: 0,
        large: true,
        caption: 'Tudo pago neste mês.',
        meter: 1,
        celebrate: true,
        onPressed: open,
        actionLabel: 'Ver as contas',
      ),
    ),
    spentCard(wentOut: wentOut + toPay),
    voucherCard(),
  ];

  /// Saiu mais do que entrou: o saldo muda de nome e perde o brilho, sem
  /// alarme (RN-1060).
  static List<Widget> negative([int justPaid = 0]) => [
    balanceCard(wentOut: tightWentOut + justPaid),
    toPayCard(justPaid),
    spentCard(wentOut: tightWentOut + justPaid),
    voucherCard(),
  ];

  /// Sem contas cadastradas e sem vale. O plano não é obrigatório (RN-1050).
  static List<Widget> noPlan([int _ = 0]) => [
    balanceCard(income: 0, wentOut: firstSpent, cents: firstBalance),
    spentCard(income: 0, wentOut: firstSpent),
  ];

  /// Antes de informar o saldo do banco, o número ainda não brilha
  /// (RN-1131).
  static List<Widget> notInformed([int justPaid = 0]) => [
    balanceCard(wentOut: wentOut + justPaid, informed: false),
    toPayCard(justPaid),
    spentCard(wentOut: wentOut + justPaid),
    voucherCard(),
  ];

  /// O saldo: o que entrou menos o que já saiu; ou [cents], quando ele parte
  /// do que a pessoa informou do banco.
  static Widget balanceCard({
    int income = HomeNumbers.income,
    int wentOut = HomeNumbers.wentOut,
    int? cents,
    bool informed = true,
  }) {
    final balance = cents ?? income - wentOut;
    final negative = balance < 0;
    return _open(
      DemoRoute.monthStatement,
      (open) => CajuiStatCard(
        label: negative ? 'Saldo negativo' : 'Saldo',
        cents: balance,
        large: true,
        tone: negative ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
        caption: 'Entrou ${_brl(income)} · saiu ${_brl(wentOut)}',
        glowing: informed && !negative,
        onPressed: open,
        actionLabel: 'Ver a conta',
      ),
    );
  }

  /// O que falta pagar, com a barra das contas já pagas: três de sete, ou
  /// quatro depois do [justPaid].
  static Widget toPayCard([int justPaid = 0]) => _open(
    DemoRoute.money,
    (open) => CajuiStatCard(
      label: 'Falta pagar',
      cents: toPay - justPaid,
      large: true,
      caption: justPaid == 0
          ? '4 contas em aberto · 1 venceu'
          : '3 contas em aberto',
      meter: (justPaid == 0 ? 3 : 4) / 7,
      onPressed: open,
      actionLabel: 'Ver as contas',
    ),
  );

  /// O que já saiu, e quanto isso é do que entrou.
  static Widget spentCard({
    int income = HomeNumbers.income,
    int wentOut = HomeNumbers.wentOut,
  }) {
    final share = income > 0 ? wentOut / income : null;
    return _open(
      DemoRoute.month,
      (open) => CajuiStatCard(
        label: 'Gastos do mês',
        cents: wentOut,
        large: true,
        caption: share == null
            ? 'Nada entrou neste mês ainda.'
            : '${(share * 100).round()}% do que entrou',
        meter: share,
        onPressed: open,
        actionLabel: 'Para onde foi',
      ),
    );
  }

  /// O vale: outra moeda, rebaixada ao lado do dinheiro.
  static Widget voucherCard() => const CajuiStatCard(
    label: 'Saldo do vale',
    cents: voucherBalance,
    large: true,
    tone: CajuiAmountTone.accent,
    caption: 'O que ainda há no vale · não se soma ao dinheiro',
    sunken: true,
  );
}
