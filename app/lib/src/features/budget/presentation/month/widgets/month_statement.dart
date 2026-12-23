import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/budget/presentation/month/widgets/salary_tile.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// "A conta": o que entrou, o que saiu e o saldo, linha por linha, como na
/// planilha. O que falta pagar vem depois do saldo, porque ainda não saiu
/// dele (RN-1161).
class MonthStatement extends StatelessWidget {
  /// Cria a conta de [month].
  const new({required this.month, super.key});

  /// O mês, com as contas já feitas pelo domínio.
  final MonthReady month;

  static const _shown = 8;

  @override
  Widget build(BuildContext context) {
    final money = month.money;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._side('Entrou', month.flow.cameIn, month.flow.totalIn),
        ..._side('Saiu', month.flow.wentOut, month.flow.totalOut),
        const SizedBox(height: CajuiSpacing.lg),
        _balance(),
        if (money.open.isNotEmpty) ...[
          const CajuiSectionTitle('Falta pagar'),
          CajuiListRow(
            title: 'Total em aberto',
            subtitle: 'Só sai do saldo quando você marcar.',
            trailing: CajuiAmountText(money.toPay.cents),
          ),
          for (final item in money.open)
            BillTile(item, key: ValueKey(item.key)),
        ],
        if (month.salaries.isNotEmpty) ...[
          const CajuiSectionTitle('Salários'),
          for (final salary in month.salaries)
            SalaryTile(
              salary,
              readOnly: month.readOnly,
              key: ValueKey(salary.source.id),
            ),
        ],
      ],
    );
  }

  static List<Widget> _side(String title, List<FlowItem> items, Money total) =>
      [
        CajuiSectionTitle(title),
        for (final item in items.take(_shown)) _line(item),
        if (items.length > _shown)
          CajuiDisclosure(
            title: 'Ver mais ${items.length - _shown}',
            children: [for (final item in items.skip(_shown)) _line(item)],
          ),
        CajuiListRow(
          title: 'Total que ${title.toLowerCase()}',
          trailing: CajuiRollingAmount(total.cents),
        ),
      ];

  static Widget _line(FlowItem item) => CajuiListRow(
    title: item.name,
    subtitle: 'dia ${item.on.day}',
    trailing: CajuiAmountText(item.amount.cents),
  );

  /// O saldo do mês. Quem informou o saldo do banco vê também o da conta, que
  /// parte daquele número e por isso pode ser outro.
  Widget _balance() {
    final left = month.record.leftOver;
    final real = month.money.balance;
    return CajuiStatCard(
      label: left.isNegative ? 'Saldo do mês, negativo' : 'Saldo do mês',
      cents: left.cents,
      large: true,
      tone: left.isNegative
          ? CajuiAmountTone.shortfall
          : CajuiAmountTone.positive,
      caption: real.isInformed
          ? '${BalanceWords.flowOf(month.record)}. Na conta há '
                '${MoneyFormat.brl(real.amount)}, a partir do saldo que você '
                'informou em ${DateLabels.dayMonth(real.since)}.'
          : BalanceWords.flowOf(month.record),
    );
  }
}
