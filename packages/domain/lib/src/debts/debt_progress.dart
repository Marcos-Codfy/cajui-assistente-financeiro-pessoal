import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/debts/debt_calendar.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Quanto de uma dívida parcelada já foi pago (RN-1034).
///
/// O calendário conta as parcelas dos meses que passaram (RN-1030). A do mês
/// corrente só conta quando a pessoa diz que pagou: é a mesma regra do saldo.
@immutable
final class DebtProgress {
  const new _({
    required this.debt,
    required this.paid,
    required this.left,
    required this.isPaidThisMonth,
  });

  /// O andamento de [debt] em [today]. [current] é a parcela deste mês, quando
  /// há uma.
  factory of(Debt debt, {required LocalDate today, Obligation? current}) {
    final onPaper = DebtCalendar.asOf(debt, today).paidInstallments;
    final paid = switch (current) {
      null => onPaper,
      Obligation(isPaid: true, :final month) => _atLeast(
        onPaper,
        debt.firstMonth.monthsUntil(month) + 1,
      ),
      Obligation(:final month) => _atMost(
        onPaper,
        debt.firstMonth.monthsUntil(month),
      ),
    }.clamp(0, debt.totalInstallments);
    return DebtProgress._(
      debt: debt,
      paid: paid,
      left: debt.informedBalance == null
          ? debt.installmentAmount * (debt.totalInstallments - paid)
          : DebtCalendar.outstandingOn(debt, today),
      isPaidThisMonth: current?.isPaid ?? false,
    );
  }

  /// O andamento como a pessoa está digitando, sem o calendário por cima: é o
  /// que o cadastro mostra antes de guardar.
  factory typed(Debt debt) => DebtProgress._(
    debt: debt,
    paid: debt.paidInstallments,
    left: debt.outstandingBalance,
    isPaidThisMonth: false,
  );

  static int _atLeast(int a, int b) => a > b ? a : b;

  static int _atMost(int a, int b) => a < b ? a : b;

  /// A dívida.
  final Debt debt;

  /// Quantas parcelas foram pagas.
  final int paid;

  /// Quanto ainda falta pagar.
  final Money left;

  /// Se a parcela deste mês já foi paga.
  final bool isPaidThisMonth;

  /// Quantas parcelas faltam.
  int get installmentsLeft => debt.totalInstallments - paid;

  /// Se tem número de parcelas para acompanhar. Conta atrasada e rotativo
  /// têm só um saldo.
  bool get isCountable =>
      debt.informedBalance == null && debt.totalInstallments > 0;

  /// Se está na reta final: até seis parcelas para acabar.
  bool get isEndingSoon => isCountable && !isDone && installmentsLeft <= 6;

  /// Se acabou.
  bool get isDone => !left.isPositive;

  /// O mês da última parcela; nulo quando não há parcela por mês.
  BudgetMonth? get endsIn =>
      debt.installmentAmount.isPositive ? debt.payoffForecast : null;
}
