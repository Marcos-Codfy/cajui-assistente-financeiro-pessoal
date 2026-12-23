import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _today = LocalDate(2026, 12, 23);
Money _brl(int reais) => Money.fromCents(reais * 100);

Debt _debt({int total = 10, int paid = 5, int dueDay = 10}) => Debt.create(
  id: 'd',
  creditor: 'Loja',
  kind: DebtKind.loan,
  installmentAmount: _brl(100),
  totalInstallments: total,
  paidInstallments: paid,
  dueDay: dueDay,
  // A sexta parcela vence em dezembro.
  firstMonth: const BudgetMonth(2026, 7),
).valueOrNull!;

Obligation _december({required bool isPaid}) => Obligation(
  kind: ObligationKind.debt,
  id: 'd',
  name: 'Loja',
  amount: _brl(100),
  month: const BudgetMonth(2026, 12),
  isPaid: isPaid,
);

void main() {
  test('RN-1034 · a parcela deste mês, vencida e não paga, não conta', () {
    final progress = DebtProgress.of(
      _debt(),
      today: _today,
      current: _december(isPaid: false),
    );

    expect(progress.paid, 5);
    expect(progress.left, _brl(500));
    expect(progress.isPaidThisMonth, isFalse);
  });

  test('RN-1034 · paga antes do vencimento, já conta', () {
    final progress = DebtProgress.of(
      _debt(dueDay: 28),
      today: _today,
      current: _december(isPaid: true),
    );

    expect(progress.paid, 6);
    expect(progress.left, _brl(400));
  });

  test('RN-1030 · os meses que passaram seguem o calendário', () {
    expect(
      DebtProgress.of(
        _debt(paid: 0),
        today: _today,
        current: _december(isPaid: false),
      ).paid,
      5,
    );
  });

  test('a última parcela paga quita a dívida', () {
    final progress = DebtProgress.of(
      _debt(total: 6),
      today: _today,
      current: _december(isPaid: true),
    );

    expect(progress.isDone, isTrue);
    expect(progress.installmentsLeft, 0);
  });

  group('RN-1035 · visão geral', () {
    final card = CreditCard.create(
      id: 'c',
      name: 'Roxo',
      closingDay: 14,
      dueDay: 21,
    ).valueOrNull!;
    final tv = CardInstallmentInProgress.create(
      id: 'tv',
      card: card,
      description: 'TV',
      amount: _brl(50),
      total: 10,
      nextNumber: 4,
      today: _today,
    ).valueOrNull!;

    DebtsOverview overview(List<Debt> debts) => DebtsOverview.of(
      Finances(
        categories: const {},
        plans: const [],
        debts: debts,
        money: MoneyFacts(cards: [card], everyCard: [card]),
      ),
      _today,
    );

    test('a parcela do cartão fica no grupo dela e não conta duas vezes', () {
      final result = overview([_debt(), tv]);

      expect(result.mine.single.debt.id, 'd');
      expect(result.onCards.single.line.name, 'TV');
      // 5 de R$ 100 e, no cartão, da 4ª à 10ª: 7 de R$ 50.
      expect(result.left, _brl(500 + 350));
    });

    test('livre quando a última acabar', () {
      expect(overview([_debt(), tv]).freeIn, const BudgetMonth(2027, 7));
      expect(overview([_debt()]).freeIn, const BudgetMonth(2027, 4));
      expect(overview(const []).freeIn, isNull);
    });

    test('dívida sem parcela por mês não tem fim previsto', () {
      final overdue = Debt.withBalance(
        id: 'o',
        creditor: 'Banco',
        kind: DebtKind.overdueBill,
        balance: _brl(900),
        monthlyPayment: Money.zero,
        dueDay: 10,
        informedOn: _today,
      ).valueOrNull!;

      expect(overview([overdue, tv]).freeIn, isNull);
    });
  });
}
