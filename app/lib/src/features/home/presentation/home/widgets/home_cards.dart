import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/money/money_page.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Os números do Início num carrossel 3D (`CajuiCoverFlow`): o saldo real,
/// o que falta pagar, quanto fica depois e o vale alimentação (ADR-034).
///
/// São três perguntas, uma por página: quanto eu tenho, o que ainda devo
/// pagar neste mês e se dá. Uma conta em aberto aparece na segunda e nunca
/// mexe na primeira. Tocar num número abre Meu dinheiro, onde se diz
/// "paguei". O tom é o do guia de voz: falta é "faltam R$ X", nunca alarme
/// (RN-1060).
abstract final class HomeCards {
  /// O carrossel de [view]. O mês com tudo pago entra em festa quando
  /// [party]. A chave guarda a página escolhida quando um aviso aparece
  /// acima.
  static Widget of(
    HomeView view, {
    required VoidCallback onOpen,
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
        if (hasBills) ...['A pagar', 'Depois'],
        if (hasVoucher) 'Vale',
      ],
      children: [
        _balance(money, onOpen),
        if (hasBills) ...[
          _toPay(money, onOpen, party: party),
          _after(money, onOpen),
        ],
        if (hasVoucher) _voucher(view),
      ],
    );
  }

  static Widget _balance(MoneyNow money, VoidCallback onOpen) {
    final negative = money.balance.amount.isNegative;
    return CajuiStatCard(
      label: BalanceWords.balance,
      cents: money.balance.amount.cents,
      large: true,
      tone: negative ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      caption: BalanceWords.balanceCaption(money),
      heroTag: MoneyPage.balanceTag,
      glowing: money.balance.isInformed && !negative,
      onPressed: onOpen,
      actionLabel: money.balance.isInformed
          ? 'Ver meu dinheiro'
          : 'Informar o saldo',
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

  static Widget _after(MoneyNow money, VoidCallback onOpen) {
    final short = money.afterBills.isNegative;
    return CajuiStatCard(
      label: BalanceWords.afterBillsLabel(money),
      cents: (short ? money.shortfall : money.afterBills).cents,
      large: true,
      tone: short ? CajuiAmountTone.shortfall : CajuiAmountTone.neutral,
      caption: BalanceWords.afterBillsCaption(money),
      onPressed: onOpen,
      actionLabel: 'Ver a conta',
    );
  }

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
