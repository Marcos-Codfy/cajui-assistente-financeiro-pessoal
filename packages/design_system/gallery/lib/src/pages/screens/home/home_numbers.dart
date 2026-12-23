import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os números do Painel, como o app os mostra: num carrossel 3D com o saldo
/// real, o que falta pagar, o que fica depois e o vale alimentação, cada
/// página com o nome embaixo. Todas levam a Meu dinheiro.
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

  /// O que fica depois de pagar tudo: R$ 1.305,20.
  static const int afterBills = balance - toPay;

  /// No mês do conserto do carro, o que já saiu.
  static const int tightWentOut = wentOut + 160640;

  /// No mês do conserto, o saldo de agora.
  static const int tightBalance = income - tightWentOut;

  /// O que já saiu nos primeiros dias de uso, antes de haver plano.
  static const int firstSpent = 34250;

  /// O saldo de quem acabou de informar o do banco.
  static const int firstBalance = 125000;

  /// Os nomes das páginas.
  static const sheetLabels = ['Saldo', 'A pagar', 'Depois', 'Vale'];

  /// Sem contas cadastradas, só o saldo.
  static const noPlanLabels = ['Saldo'];

  /// O cartão que [card] monta, levando a Meu dinheiro, como no app.
  static Widget _open(CajuiStatCard Function(VoidCallback open) card) =>
      Builder(builder: (context) => card(DemoNav.to(context, DemoRoute.money)));

  /// O carrossel com [pages], cada uma com o nome de [labels]. A chave
  /// guarda a página escolhida quando um aviso aparece acima, como no app.
  static Widget carousel(
    List<Widget> pages, {
    List<String> labels = sheetLabels,
  }) => CajuiCoverFlow(
    key: const ValueKey('numeros-do-mes'),
    semanticLabel: 'Meu dinheiro',
    pageLabels: labels.take(pages.length).toList(),
    children: pages,
  );

  /// O mês andando, com quatro contas em aberto.
  static List<Widget> closing() => [
    balanceCard(balance),
    toPayCard(),
    _open(
      (open) => CajuiStatCard(
        label: 'Depois de pagar tudo',
        cents: afterBills,
        large: true,
        caption: 'É o que fica se você pagar as contas em aberto hoje.',
        onPressed: open,
        actionLabel: 'Ver a conta',
      ),
    ),
    voucherCard(),
  ];

  /// Tudo pago: o cartão "Falta pagar" chega a zero e faz a festa, uma vez
  /// por mês.
  static List<Widget> allPaid() => [
    _open(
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
    balanceCard(afterBills),
    voucherCard(),
  ];

  /// O saldo não cobre as contas: a falta entra em silêncio, sem brilho
  /// (RN-1060).
  static List<Widget> short() => [
    balanceCard(tightBalance),
    toPayCard(),
    _open(
      (open) => CajuiStatCard(
        label: 'Faltam para pagar tudo',
        cents: toPay - tightBalance,
        large: true,
        tone: CajuiAmountTone.shortfall,
        caption: 'O saldo de hoje não cobre as contas em aberto.',
        onPressed: open,
        actionLabel: 'Ver a conta',
      ),
    ),
    voucherCard(),
  ];

  /// Sem contas cadastradas, só o saldo. O plano não é obrigatório
  /// (RN-1050).
  static List<Widget> noPlan() => [balanceCard(firstBalance)];

  /// Antes de informar o saldo do banco, o número é parcial e a frase diz
  /// o que falta fazer (RN-1131).
  static List<Widget> notInformed() => [
    _open(
      (open) => CajuiStatCard(
        label: 'Meu saldo',
        cents: balance,
        large: true,
        tone: CajuiAmountTone.positive,
        caption:
            'Só o que entrou menos o que saiu neste mês. Informe o saldo do '
            'banco para o número ficar certo.',
        onPressed: open,
        actionLabel: 'Informar o saldo',
      ),
    ),
    toPayCard(),
  ];

  /// O saldo real.
  static Widget balanceCard(int cents) => _open(
    (open) => CajuiStatCard(
      label: 'Meu saldo',
      cents: cents,
      large: true,
      tone: CajuiAmountTone.positive,
      caption: 'O que há na conta hoje. Conta só sai daqui quando você paga.',
      glowing: true,
      onPressed: open,
      actionLabel: 'Ver meu dinheiro',
    ),
  );

  /// O que falta pagar, com a barra das contas já pagas: três de sete.
  static Widget toPayCard() => _open(
    (open) => CajuiStatCard(
      label: 'Falta pagar',
      cents: toPay,
      large: true,
      caption: '4 contas em aberto · 1 venceu',
      meter: 3 / 7,
      onPressed: open,
      actionLabel: 'Ver as contas',
    ),
  );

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
