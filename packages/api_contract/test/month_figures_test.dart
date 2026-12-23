import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _today = LocalDate(2026, 10, 10);

/// R$ 300 no banco, uma conta de R$ 500 e o salário de R$ 1.000 por cair.
final Finances _finances = Finances(
  categories: const {},
  plans: [
    BudgetPlan(
      salaries: const [
        IncomeSource(
          id: 'salario',
          name: 'Salário',
          tender: Tender.cash,
          expectedAmount: Money.fromCents(100000),
          expectedDay: 5,
        ),
      ],
      voucher: const Money.fromCents(40000),
      lines: [
        BudgetLine.create(
          id: 'aluguel',
          name: 'Aluguel',
          amount: const Money.fromCents(50000),
          group: LineGroup.fixedBill,
          categoryId: 'rent',
          dueDay: 15,
        ).valueOrNull!,
      ],
    ),
  ],
  money: MoneyFacts(
    anchor: BalanceAnchor(
      amount: const Money.fromCents(30000),
      on: _today,
      definedAt: DateTime.utc(2026, 10, 10, 12),
    ),
  ),
);

final MonthFigures _sample = MonthFigures.of(_finances, _today);

void main() {
  group('os números da tela que vão junto da pergunta à Juju', () {
    test('ida e volta: o que o celular manda é o que o servidor lê', () {
      final read = MonthFigures.fromJson(_sample.toJson())!;

      expect(read.period, '2026-10');
      expect((read.hasPlan, read.isInformed), (true, true));
      expect(read.balance.cents, 30000);
      expect(read.toPay.cents, 50000);
      expect(read.toJson(), _sample.toJson());
    });

    test('o que falta depois de pagar tudo não conta o salário por cair', () {
      expect(_sample.afterBills.cents, -20000);
      expect(_sample.shortfall.cents, 20000);
      expect(_sample.expectedIncome.cents, 100000);
    });

    test('RN-111 · o vale vai separado do saldo', () {
      expect(_sample.voucher.cents, 40000);
      expect(_sample.balance.cents, 30000);
    });

    test('corpo malformado, ou o formato de um app antigo, vira nulo', () {
      final json = _sample.toJson();

      expect(MonthFigures.fromJson(null), isNull);
      expect(MonthFigures.fromJson('saldo'), isNull);
      expect(MonthFigures.fromJson({...json, 'balance': '250,00'}), isNull);
      expect(MonthFigures.fromJson({...json}..remove('owed')), isNull);
      expect(MonthFigures.fromJson({...json, 'period': 'x' * 11}), isNull);
      expect(MonthFigures.fromJson({...json, 'hasPlan': 'sim'}), isNull);
      expect(
        MonthFigures.fromJson(const {
          'period': '2026-10',
          'hasPlan': true,
          'cashIncome': 300000,
          'result': 25000,
          'owed': 0,
        }),
        isNull,
      );
    });
  });
}
