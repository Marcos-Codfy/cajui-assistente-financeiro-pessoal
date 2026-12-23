import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../support/household.dart';

Money _brl(num reais) => Money.fromCents((reais * 100).round());

final _today = LocalDate(2026, 10, 20);

IncomeReceipt _received(num reais, int day, {Tender tender = Tender.cash}) =>
    IncomeReceipt(
      id: 'r$day${tender.name}',
      tender: tender,
      amount: _brl(reais),
      receivedOn: LocalDate(2026, 10, day),
    );

Entry _spent(int cents, int day, {String? id, PaymentLine? line}) => spend(
  cents,
  id: id ?? 'e$day',
  category: 'groceries',
  on: LocalDate(2026, 10, day),
  line: line,
);

PaymentLine _by(PaymentMethodKind kind, int cents) => PaymentLine(
  paymentMethodId: kind.name,
  kind: kind,
  amount: Money.fromCents(cents),
);

BalanceAnchor _informed(num reais, int day, {Set<String> covered = const {}}) =>
    BalanceAnchor(
      amount: _brl(reais),
      on: LocalDate(2026, 10, day),
      definedAt: DateTime.utc(2026, 10, day, 15),
      covered: covered,
    );

RealBalance _balance({
  List<Entry> entries = const [],
  List<IncomeReceipt> receipts = const [],
  MoneyFacts money = const MoneyFacts(),
}) => Finances(
  categories: householdCategories,
  plans: [householdPlan()],
  entries: entries,
  receipts: receipts,
  money: money,
).moneyOn(_today).balance;

void main() {
  group('RN-1130 · o saldo só muda com o que aconteceu', () {
    test(r'informou R$ 2.000, gastou R$ 50 no Pix: tem R$ 1.950, mesmo com '
        r'R$ 1.270 de contas cadastradas', () {
      final balance = _balance(
        entries: [_spent(5000, 12)],
        money: MoneyFacts(anchor: _informed(2000, 10)),
      );

      expect(balance.amount, _brl(1950));
    });

    test('compra no crédito não sai do saldo; a fatura paga sai', () {
      final purchase = _spent(
        10000,
        12,
        line: _by(PaymentMethodKind.creditCard, 10000),
      );
      final anchor = _informed(2000, 10);

      expect(
        _balance(
          entries: [purchase],
          money: MoneyFacts(anchor: anchor),
        ).amount,
        _brl(2000),
      );
      expect(
        _balance(
          entries: [purchase],
          money: MoneyFacts(
            anchor: anchor,
            settlements: [
              Settlement(
                id: 's1',
                cardId: 'creditCard',
                dueMonth: october,
                amount: _brl(100),
                paidOn: LocalDate(2026, 10, 15),
              ),
            ],
          ),
        ).amount,
        _brl(1900),
      );
    });

    test('RN-111 · o vale não entra nem sai do saldo', () {
      final balance = _balance(
        entries: [
          _spent(8000, 12, line: _by(PaymentMethodKind.mealVoucher, 8000)),
        ],
        receipts: [_received(500, 11, tender: Tender.mealVoucher)],
        money: MoneyFacts(anchor: _informed(2000, 10)),
      );

      expect(balance.amount, _brl(2000));
    });

    test('guardar numa meta tira do saldo, e tirar da meta devolve', () {
      GoalDeposit deposit(String id, num reais) => GoalDeposit(
        id: id,
        goalId: 'reserva',
        amount: _brl(reais),
        on: LocalDate(2026, 10, 12),
      );
      final balance = _balance(
        money: MoneyFacts(
          anchor: _informed(2000, 10),
          deposits: [deposit('d1', 300), deposit('d2', -100)],
        ),
      );

      expect(balance.amount, _brl(1800));
    });

    test('o saldo pode ficar negativo, sem virar zero', () {
      final balance = _balance(
        entries: [_spent(15000, 12)],
        money: MoneyFacts(anchor: _informed(100, 10)),
      );

      expect(balance.amount, _brl(-50));
    });
  });

  group('RN-1131 · o saldo informado é o ponto de partida', () {
    test('o que veio antes dele já está nele, mesmo lançado com atraso', () {
      final balance = _balance(
        entries: [_spent(5000, 9)],
        receipts: [_received(900, 5)],
        money: MoneyFacts(anchor: _informed(2000, 10)),
      );

      expect(balance.amount, _brl(2000));
    });

    test('no mesmo dia, desconta só o que foi lançado depois de informar', () {
      final balance = _balance(
        entries: [
          _spent(3000, 10, id: 'antes'),
          _spent(5000, 10, id: 'depois'),
        ],
        money: MoneyFacts(
          anchor: _informed(2000, 10, covered: {'entry-antes'}),
        ),
      );

      expect(balance.amount, _brl(1950));
    });

    test('entre dois aparelhos, vale o informado por último', () {
      final (old, recent) = (_informed(2000, 10), _informed(1500, 14));

      expect(BalanceAnchor.newest([recent, old]), same(recent));
      expect(BalanceAnchor.newest([old, recent]), same(recent));
      expect(BalanceAnchor.newest(const []), isNull);
    });
  });

  test('RN-1132 · sem saldo informado, é o que entrou menos o que saiu no mês, '
      'e o salário esperado não conta', () {
    final balance = _balance(
      entries: [
        _spent(20000, 12),
        spend(
          99900,
          id: 'setembro',
          category: 'groceries',
          on: LocalDate(2026, 9, 28),
        ),
      ],
      receipts: [_received(1000, 5)],
    );

    expect(balance.isInformed, isFalse);
    expect(balance.amount, _brl(800));
  });
}
