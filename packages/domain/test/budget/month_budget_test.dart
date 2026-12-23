import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../support/household.dart';

Money _brl(num reais) => Money.fromCents((reais * 100).round());

void main() {
  group('RN-1138 · o previsto e o gasto, lado a lado', () {
    test('sem gasto, o previsto não vira gasto', () {
      final month = household().budgetFor(october);

      expect(month.cashIncome, _brl(3300));
      expect(month.plannedOf(Block.fixed), _brl(1270));
      expect(month.plannedOf(Block.subscription), _brl(60));
      expect(month.plannedOf(Block.variable), _brl(1100));
      expect(month.plannedOf(Block.debt), _brl(120));
      expect(month.tithe, _brl(330));
      expect(month.totalSpent, Money.zero);
    });

    test('gastar abaixo ou acima do previsto não muda o previsto', () {
      final month = household(
        entries: [
          spend(70000, category: 'groceries', on: LocalDate(2026, 10, 3)),
          spend(
            15000,
            id: 'e2',
            category: 'transport',
            on: LocalDate(2026, 10, 4),
          ),
        ],
      ).budgetFor(october);
      BudgetItem item(String id) =>
          month.items.firstWhere((item) => item.categoryId == id);

      expect(month.spentOf(Block.variable), _brl(850));
      expect(month.plannedOf(Block.variable), _brl(1100));
      expect(item('transport').leftInPlan, _brl(250));
      expect(item('groceries').leftInPlan, Money.zero);
    });

    test('o que se paga de dívida aparece em dívidas, uma vez', () {
      final month = household(
        entries: [
          spend(
            12000,
            category: 'interest-and-fees',
            on: LocalDate(2026, 10, 10),
          ),
        ],
      ).budgetFor(october);

      expect(month.spentOf(Block.debt), _brl(120));
      expect(month.spentOf(Block.variable), Money.zero);
    });

    test('RN-1017 · dízimo zero não prevê nada', () {
      final month = household(plans: [householdPlan(titheBasisPoints: 0)])
          .budgetFor(october);

      expect(month.tithe, Money.zero);
    });
  });

  group('RN-1006 · o que entra', () {
    test('salário recebido substitui o esperado; entrada avulsa soma', () {
      final month = household(
        receipts: [
          IncomeReceipt(
            id: 'r1',
            sourceId: 'salary-a',
            tender: Tender.cash,
            amount: _brl(1750),
            receivedOn: LocalDate(2026, 10, 5),
          ),
          IncomeReceipt(
            id: 'r2',
            tender: Tender.cash,
            amount: _brl(200),
            receivedOn: LocalDate(2026, 10, 12),
          ),
        ],
      ).budgetFor(october);

      expect(month.cashIncome, _brl(1750 + 1500 + 200));
    });

    test('vale creditado no mês vale no lugar do previsto', () {
      final finances = household(
        receipts: [
          IncomeReceipt(
            id: 'v1',
            tender: Tender.mealVoucher,
            amount: _brl(450),
            receivedOn: LocalDate(2026, 10, 1),
          ),
        ],
      );

      expect(finances.voucherIn(october), _brl(450));
      expect(finances.voucherIn(const BudgetMonth(2026, 11)), _brl(500));
    });
  });
}
