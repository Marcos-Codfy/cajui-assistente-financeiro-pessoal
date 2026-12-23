import 'package:domain/domain.dart';

/// Os números que a pessoa está vendo, mandados junto com a pergunta.
///
/// A Juju responde com eles, e não com os do servidor, que podem estar
/// alguns segundos atrás do celular (ADR-029). Desde o saldo real (ADR-034)
/// são os do dinheiro de hoje: o que há, o que falta pagar e o que fica.
/// O formato antigo, de um app desatualizado, é ignorado, e o servidor usa
/// os próprios números.
final class MonthFigures {
  const new _({
    required this.period,
    required this.hasPlan,
    required this.isInformed,
    required this._amounts,
  });

  /// Os números de [finances] em [today].
  factory of(Finances finances, LocalDate today) {
    final money = finances.moneyOn(today);
    final month = today.budgetMonth;
    final record = finances.recordOf(month);
    return MonthFigures._(
      period: '$month',
      hasPlan: !finances.plan.isEmpty,
      isInformed: money.balance.isInformed,
      amounts: {
        'balance': money.balance.amount,
        'cameIn': record.cameIn,
        'wentOut': record.wentOut,
        'toPay': money.toPay,
        'afterBills': money.afterBills,
        'expectedIncome': money.expectedIncome,
        'voucher': finances.voucherIn(month),
        'owed': finances.owedOn(today),
      },
    );
  }

  static const List<String> _fields = [
    'balance',
    'cameIn',
    'wentOut',
    'toPay',
    'afterBills',
    'expectedIncome',
    'voucher',
    'owed',
  ];

  /// O mês, "2026-12".
  final String period;

  /// Se há "Minhas contas" cadastradas.
  final bool hasPlan;

  /// Se o saldo parte do que a pessoa informou do banco; sem isso é só o
  /// que entrou menos o que saiu no mês.
  final bool isInformed;

  final Map<String, Money> _amounts;

  /// O dinheiro de agora.
  Money get balance => _amounts['balance']!;

  /// O que entrou na conta no mês.
  Money get cameIn => _amounts['cameIn']!;

  /// O que saiu da conta no mês.
  Money get wentOut => _amounts['wentOut']!;

  /// O que falta pagar.
  Money get toPay => _amounts['toPay']!;

  /// O que fica depois de pagar tudo; negativo quando falta.
  Money get afterBills => _amounts['afterBills']!;

  /// Os salários que ainda não caíram.
  Money get expectedIncome => _amounts['expectedIncome']!;

  /// O vale do mês, que nunca se soma ao dinheiro (RN-111).
  Money get voucher => _amounts['voucher']!;

  /// Quanto ainda se deve ao todo.
  Money get owed => _amounts['owed']!;

  /// Quanto falta para pagar tudo; zero quando o saldo cobre.
  Money get shortfall => (-afterBills).orZeroIfNegative;

  /// Os números em JSON.
  Map<String, Object?> toJson() => {
    'period': period,
    'hasPlan': hasPlan,
    'informed': isInformed,
    for (final MapEntry(:key, :value) in _amounts.entries) key: value.cents,
  };

  /// Os números de [json]; nulo se algo faltar ou vier fora do formato.
  static MonthFigures? fromJson(Object? json) {
    if (json is! Map) return null;
    final (period, hasPlan, informed) = (
      json['period'],
      json['hasPlan'],
      json['informed'],
    );
    if (period is! String || period.length > 10) return null;
    if (hasPlan is! bool || informed is! bool) return null;
    final amounts = <String, Money>{};
    for (final field in _fields) {
      final value = json[field];
      if (value is! int) return null;
      amounts[field] = Money.fromCents(value);
    }
    return MonthFigures._(
      period: period,
      hasPlan: hasPlan,
      isInformed: informed,
      amounts: amounts,
    );
  }
}
