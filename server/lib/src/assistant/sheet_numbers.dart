import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/context_number.dart';
import 'package:server/src/assistant/context_number_kind.dart';

/// Os números do saldo real (ADR-034) no contexto da Juju: o que há na
/// conta, o que entrou e saiu, o que falta pagar, o que fica depois e quanto
/// ainda se deve.
///
/// São os mesmos do Painel, feitos pelo domínio (RN-915). O contexto não
/// cresce com o tamanho do plano: trinta contas viram um número só (RN-912).
abstract final class SheetNumbers {
  /// Os números de [finances] em [today].
  static List<ContextNumber> of(Finances finances, LocalDate today) =>
      from(MonthFigures.of(finances, today), today);

  /// Os mesmos números, a partir de [figures] já feitos — os que o celular
  /// manda junto da pergunta, para a Juju dizer o que está na tela dele.
  static List<ContextNumber> from(MonthFigures figures, LocalDate today) => [
    ..._balance(figures, today),
    ..._bills(figures),
    if (figures.owed.isPositive)
      _number(
        'Quanto ainda devo, com as parcelas de cartão',
        figures.owed,
        '$today',
      ),
  ];

  static Iterable<ContextNumber> _balance(
    MonthFigures money,
    LocalDate today,
  ) sync* {
    yield _number(
      money.isInformed
          ? 'Meu saldo agora'
          : 'Meu saldo agora (parcial: o saldo do banco não foi informado, é '
                'só o que entrou menos o que saiu no mês)',
      money.balance,
      '$today',
    );
    yield _number('Entrou na conta no mês', money.cameIn, money.period);
    yield _number('Saiu da conta no mês', money.wentOut, money.period);
  }

  static Iterable<ContextNumber> _bills(MonthFigures money) sync* {
    if (!money.hasPlan && !money.toPay.isPositive) return;
    final period = money.period;
    yield _number(
      'Falta pagar neste mês (ainda não saiu do saldo)',
      money.toPay,
      period,
      kind: ContextNumberKind.plan,
    );
    yield money.afterBills.isNegative
        ? _number(
            'Faltam para pagar tudo',
            money.shortfall,
            period,
            kind: ContextNumberKind.projection,
          )
        : _number(
            'Saldo depois de pagar tudo',
            money.afterBills,
            period,
            kind: ContextNumberKind.projection,
          );
    yield* _expected(money);
  }

  /// O que ainda não aconteceu: o salário a cair e o vale do mês.
  static Iterable<ContextNumber> _expected(MonthFigures money) sync* {
    final period = money.period;
    if (money.expectedIncome.isPositive) {
      yield _number(
        'Salário que ainda deve entrar (não está no saldo)',
        money.expectedIncome,
        period,
        kind: ContextNumberKind.plan,
      );
    }
    if (money.voucher.isPositive) {
      yield _number(
        'Vale do mês (só compra comida)',
        money.voucher,
        period,
        kind: ContextNumberKind.plan,
      );
    }
  }

  /// O identificador sai depois, em sequência com o resto do contexto.
  static ContextNumber _number(
    String label,
    Money amount,
    String period, {
    ContextNumberKind kind = ContextNumberKind.fact,
  }) => ContextNumber(
    id: '',
    label: label,
    kind: kind,
    period: period,
    amount: amount,
  );
}
