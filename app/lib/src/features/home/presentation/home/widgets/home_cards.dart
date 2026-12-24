import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/money/money_page.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Os números do Início num carrossel 3D (`CajuiCoverFlow`): o saldo, o que
/// falta pagar, os gastos do mês e o vale alimentação (ADR-034).
///
/// Uma pergunta por página. Conta em aberto aparece na segunda e nunca mexe
/// na primeira. O tom é o do guia de voz: falta é "faltam R$ X", nunca
/// alarme (RN-1060).
abstract final class HomeCards {
  /// O carrossel de [view]. [onBills] abre o que falta pagar, e [onMonth], o
  /// mês, na conta ou em "Para onde foi". O mês com tudo pago entra em festa
  /// quando [party]. A chave guarda a página escolhida quando um aviso
  /// aparece acima.
  static Widget of(
    HomeView view, {
    required VoidCallback onBills,
    required void Function({required bool statement}) onMonth,
    bool party = false,
  }) {
    final money = view.money;
    final hasBills = money.obligations.isNotEmpty;
    final hasVoucher =
        view.budget.voucher.isPositive || view.voucherBalance.isPositive;
    return CajuiCoverFlow(
      key: const ValueKey('numeros-do-mes'),
      semanticLabel: 'Meu dinheiro',
      pageLabels: [
        'Saldo',
        if (hasBills) 'A pagar',
        'Gastos',
        if (hasVoucher) 'Vale',
      ],
      children: [
        _balance(view, () => onMonth(statement: true)),
        if (hasBills) _toPay(money, onBills, party: party),
        _spent(view.record, () => onMonth(statement: false)),
        if (hasVoucher) _voucher(view),
      ],
    );
  }

  static Widget _balance(HomeView view, VoidCallback onOpen) {
    final balance = view.money.balance;
    final negative = balance.amount.isNegative;
    return CajuiStatCard(
      label: negative ? BalanceWords.negativeBalance : BalanceWords.balance,
      cents: balance.amount.cents,
      large: true,
      tone: negative ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      caption: BalanceWords.originOf(view.money, view.record),
      heroTag: MoneyPage.balanceTag,
      glowing: balance.isInformed && !negative,
      onPressed: onOpen,
      actionLabel: 'Ver a conta',
    );
  }

  /// A chave muda uma vez só, quando a festa começa: é o que a faz rodar à
  /// vista.
  static Widget _toPay(
    MoneyNow money,
    VoidCallback onOpen, {
    required bool party,
  }) => CajuiStatCard(
    key: ValueKey(('to-pay', party)),
    label: 'Falta pagar',
    cents: money.toPay.cents,
    large: true,
    caption: BalanceWords.toPayCaption(money),
    meter: _paidShare(money),
    celebrate: party,
    onPressed: onOpen,
    actionLabel: 'Ver as contas',
  );

  static Widget _spent(MonthRecord record, VoidCallback onOpen) =>
      CajuiStatCard(
        label: 'Gastos do mês',
        cents: record.wentOut.cents,
        large: true,
        caption: BalanceWords.spentShareOf(record),
        meter: record.spentShare,
        onPressed: onOpen,
        actionLabel: 'Para onde foi',
      );

  /// A barra das contas já pagas: enche conforme a pessoa paga.
  static double _paidShare(MoneyNow money) =>
      money.paid.length / money.obligations.length;

  static Widget _voucher(HomeView view) => CajuiStatCard(
    label: view.voucherBalance.isPositive
        ? 'Saldo do vale'
        : 'Vale alimentação do mês',
    cents:
        (view.voucherBalance.isPositive
                ? view.voucherBalance
                : view.budget.voucher)
            .cents,
    large: true,
    tone: CajuiAmountTone.accent,
    caption: view.voucherBalance.isPositive
        ? 'O que ainda há no vale · não se soma ao dinheiro'
        : 'O vale do mês · não se soma ao dinheiro',
    sunken: true,
  );
}
