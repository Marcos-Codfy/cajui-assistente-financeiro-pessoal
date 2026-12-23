import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../reminders/reminder_household.dart';
import '../support/household.dart';

Money _brl(num reais) => Money.fromCents((reais * 100).round());

Entry _spend(num reais, String category, LocalDate on, String id) =>
    spend(_brl(reais).cents, category: category, on: on, id: id);

MoneyFacts _informed(num reais, {List<CoachNote> notes = const []}) =>
    MoneyFacts(
      anchor: BalanceAnchor(
        amount: _brl(reais),
        on: reminderToday,
        definedAt: DateTime.utc(2026, 10, 7),
      ),
      notes: notes,
    );

/// Um mês sem conta nenhuma, para isolar o que está sendo testado.
Finances _bare({
  List<Entry> entries = const [],
  MoneyFacts money = const MoneyFacts(),
}) => Finances(
  categories: householdCategories,
  plans: const [],
  entries: entries,
  money: money,
);

void main() {
  group('RN-1152 · o período se compara com um igual', () {
    test('do dia 1 ao dia 10 se compara com 1 a 10 do mês passado', () {
      final range = DayRange.monthToDate(LocalDate(2026, 10, 10));
      expect(
        range.before,
        DayRange(LocalDate(2026, 9, 1), LocalDate(2026, 9, 10)),
      );
    });

    test('mês inteiro se compara com mês inteiro, mesmo de outro tamanho', () {
      expect(
        DayRange.ofMonth(const BudgetMonth(2026, 3)).before,
        DayRange.ofMonth(const BudgetMonth(2026, 2)),
      );
    });

    test('a semana se compara com os sete dias anteriores', () {
      final week = DayRange.weekEnding(LocalDate(2026, 10, 11));
      expect(week.length, 7);
      expect(
        week.before,
        DayRange(LocalDate(2026, 9, 28), LocalDate(2026, 10, 4)),
      );
    });
  });

  group('RN-1152 · o relatório', () {
    final day = LocalDate(2026, 10, 7);
    final report = PeriodReport.of(
      _bare(
        entries: [
          _spend(90, 'groceries', day, 'a'),
          _spend(20, 'transport', day.addDays(-2), 'b'),
          _spend(50, 'groceries', day.addDays(-8), 'c'),
          _spend(18, 'transport', day.addDays(-8), 'd'),
          spend(
            4000,
            category: 'groceries',
            on: day,
            id: 'vale',
            line: PaymentLine(
              paymentMethodId: 'voucher',
              kind: PaymentMethodKind.mealVoucher,
              amount: _brl(40),
            ),
          ),
        ],
      ),
      DayRange.weekEnding(day),
      today: day,
    );

    test('dinheiro e vale ficam à parte', () {
      expect(report.spent.cash, _brl(110));
      expect(report.spent.mealVoucher, _brl(40));
      expect(report.spentBefore.cash, _brl(68));
      expect(report.wentOut, _brl(110));
    });

    test(
      'só a mudança grande é apontada: dois reais a mais no ônibus não é',
      () {
        expect(report.biggestRise?.name, 'Mercado');
        expect(report.biggestRise?.difference, _brl(40));
        expect(report.biggestDrop, isNull);
      },
    );

    test('dia sem lançamento é contado até hoje, e não até o fim', () {
      expect(report.silentDays, 5);
      final month = PeriodReport.of(
        _bare(entries: [_spend(1, 'health', LocalDate(2026, 10, 1), 'x')]),
        DayRange.ofMonth(october),
        today: LocalDate(2026, 10, 3),
      );
      expect(month.silentDays, 2);
    });
  });

  group('RN-1153 · posso comprar?', () {
    MoneyNow money({required num balance, num income = 0}) => MoneyNow(
      today: reminderToday,
      balance: _bare(money: _informed(balance)).moneyOn(reminderToday).balance,
      obligations: [
        Obligation(
          kind: ObligationKind.bill,
          id: 'luz',
          name: 'Luz',
          amount: _brl(200),
          month: october,
        ),
      ],
      expectedIncome: _brl(income),
    );

    PurchaseVerdict verdict(num price, MoneyNow now, {int times = 1}) =>
        PurchaseCheck(
          money: now,
          price: _brl(price),
          installments: times,
        ).verdict;

    test('cabe até o último centavo depois das contas', () {
      expect(verdict(300, money(balance: 500)), PurchaseVerdict.fits);
      expect(
        verdict(300.01, money(balance: 500)),
        PurchaseVerdict.leavesBillsShort,
      );
    });

    test('o que só cabe com o salário é dito como espera', () {
      expect(
        verdict(400, money(balance: 500, income: 1000)),
        PurchaseVerdict.waitsForIncome,
      );
    });

    test('mais que o saldo não dá, mesmo com salário a caminho', () {
      expect(
        verdict(600, money(balance: 500, income: 5000)),
        PurchaseVerdict.notEnough,
      );
    });

    test('parcelada pesa a parcela, arredondada para cima, e não mexe no '
        'saldo', () {
      final check = PurchaseCheck(
        money: money(balance: 500),
        price: _brl(1000),
        installments: 3,
      );
      expect(check.monthly.cents, 33334);
      expect(check.balanceAfter, _brl(500));
      expect(check.shortfall.cents, 3334);
    });
  });

  group('RN-1154 · o ritmo do mês', () {
    test('a média do dia a dia projeta o fim do mês', () {
      final pace = MonthPace.of(
        _bare(
          entries: [_spend(100, 'groceries', LocalDate(2026, 10, 4), 'a')],
          money: _informed(1000),
        ),
        LocalDate(2026, 10, 10),
      )!;
      expect(pace.perDay, _brl(10));
      expect(pace.daysLeft, 21);
      expect(pace.endsWith, _brl(790));
    });

    test('conta fixa não entra na média, porque já está em falta pagar', () {
      final pace = MonthPace.of(
        _bare(entries: [_spend(900, 'rent', LocalDate(2026, 10, 4), 'a')]),
        LocalDate(2026, 10, 10),
      )!;
      expect(pace.perDay, Money.zero);
    });

    test('no começo do mês não há média que valha', () {
      expect(MonthPace.of(_bare(), LocalDate(2026, 10, 4)), isNull);
    });
  });

  group('RN-1151 · a próxima atitude é uma só', () {
    test('conta vencida vem antes de tudo', () {
      final step = NextStep.of(reminderFinances(), LocalDate(2026, 10, 11));
      expect(step.kind, NextStepKind.payLate);
      expect(step.amount!.isPositive, isTrue);
    });

    test('RN-1135 · com um lançamento parecido, pergunta em vez de mandar '
        'pagar de novo', () {
      final step = NextStep.of(
        reminderFinances(
          entries: [_spend(1000, 'rent', LocalDate(2026, 10, 9), 'p1')],
        ),
        LocalDate(2026, 10, 11),
      );
      expect((step.kind, step.name), (NextStepKind.confirmPayment, 'Aluguel'));
    });

    test('sem o saldo do banco, pede o saldo em vez de dizer que falta', () {
      expect(
        NextStep.of(_bare(), reminderToday).kind,
        NextStepKind.informBalance,
      );
    });

    test('o combinado que venceu é cobrado pelo texto dele', () {
      final note = CoachNote(
        id: 'n',
        kind: CoachNoteKind.agreement,
        text: 'Segurar o delivery',
        definedAt: DateTime.utc(2026, 10),
        reviewOn: reminderToday,
      );
      final step = NextStep.of(
        _bare(money: _informed(100, notes: [note])),
        reminderToday,
      );
      expect(step.kind, NextStepKind.reviewAgreement);
      expect(step.name, 'Segurar o delivery');
    });

    test(
      'a meta só é lembrada se o dinheiro dá e nada foi guardado no mês',
      () {
        NextStepKind kindWith(num balance, {bool saved = false}) => NextStep.of(
          _bare(
            money: MoneyFacts(
              anchor: _informed(balance).anchor,
              goals: [
                SavingsGoal(
                  id: 'g',
                  name: 'Reserva',
                  target: _brl(300),
                  byMonth: const BudgetMonth(2026, 12),
                  definedAt: DateTime.utc(2026, 10),
                ),
              ],
              deposits: [
                if (saved)
                  GoalDeposit(
                    id: 'd',
                    goalId: 'g',
                    amount: _brl(10),
                    on: reminderToday,
                  ),
              ],
            ),
          ),
          reminderToday,
        ).kind;

        expect(kindWith(500), NextStepKind.saveForGoal);
        expect(kindWith(50), NextStepKind.carryOn);
        expect(kindWith(500, saved: true), NextStepKind.carryOn);
      },
    );
  });
}
