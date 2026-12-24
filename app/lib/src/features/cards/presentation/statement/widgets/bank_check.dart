import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Conferir a fatura calculada com o total que o banco mostra. A diferença
/// vira um aviso, e nunca um gasto de ajuste (RN-331).
class BankCheck extends StatefulWidget {
  /// Cria a conferência de [statement].
  const new({required this.statement, super.key});

  /// A fatura calculada.
  final CardStatement statement;

  @override
  State<BankCheck> createState() => _BankCheckState();
}

class _BankCheckState extends State<BankCheck> {
  Money? _bankTotal;

  static String _brl(Money amount) => BrlFormatter.format(amount.cents);

  Future<void> _compare() async {
    final cents = await context
        .coordinator(budgetCoordinatorProvider)
        .askAmount(
          title: 'Conferir com o banco',
          label: 'Total da fatura no app do banco',
          explanation:
              'Se o total do banco for maior, a diferença aparece como valor '
              'ainda não identificado, que costuma ser uma compra por lançar. '
              'O Cajui nunca cria um gasto de ajuste para fechar a conta.',
        );
    if (cents != null) setState(() => _bankTotal = Money.fromCents(cents));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_bankTotal case final bank?) _difference(bank),
      CajuiButton(
        label: 'Conferir com o banco',
        variant: CajuiButtonVariant.ghost,
        onPressed: _compare,
      ),
    ],
  );

  Widget _difference(Money bank) {
    final unidentified = widget.statement.unidentifiedGiven(bank);
    if (unidentified.isZero) {
      return const CajuiNotice(
        intent: CajuiNoticeIntent.positive,
        what: 'O total bate com o do banco.',
      );
    }
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: unidentified.isPositive
          ? '${_brl(unidentified)} ainda não identificados.'
          : 'O banco cobrou ${_brl(-unidentified)} a menos que o calculado.',
      meaning: unidentified.isPositive
          ? 'Pode ser uma compra que falta lançar, ou juros e tarifa.'
          : 'Pode haver um estorno que ainda não foi lançado.',
    );
  }
}
