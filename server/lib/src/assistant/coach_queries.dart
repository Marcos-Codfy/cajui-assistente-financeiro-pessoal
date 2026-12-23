import 'package:domain/domain.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// As contas que a Juju pede em vez de fazer (RN-1151 a RN-1155): o relatório
/// de um período, "posso comprar?" e a soma de valores conhecidos.
///
/// Cada valor sai pronto para ser dito, "R\$ 1.234,56": converter centavos
/// era onde o modelo mais errava.
final class CoachQueries {
  /// Cria as consultas sobre [state].
  const new({required this.state, required this.clock});

  /// A projeção do livro.
  final LedgerState state;

  /// De onde vem o dia de hoje.
  final Clock clock;

  static const _maxCategories = 12;
  static const _maxEntries = 5;
  static const _maxDays = 400;
  static const _maxValues = 40;

  /// O relatório do período de [args], comparado com o anterior.
  Map<String, Object?> report(Map<String, Object?> args) {
    final today = clock.today();
    final range = _rangeOf(args, today);
    final report = PeriodReport.of(
      ServerFinances.of(state),
      range,
      today: today,
    );
    return {
      'de': '${range.start}',
      'ate': '${range.end}',
      'comparado_com': '${range.before}',
      'entrou_na_conta': _brl(report.cameIn),
      'saiu_da_conta': _brl(report.wentOut),
      'gasto_em_dinheiro': _brl(report.spent.cash),
      'gasto_antes': _brl(report.spentBefore.cash),
      'gasto_no_vale': _brl(report.spent.mealVoucher),
      'media_por_dia': _brl(_perDay(report, today)),
      'dias_sem_lancamento': report.silentDays,
      'categorias': [
        for (final change in report.categories.take(_maxCategories))
          _change(change),
      ],
      'maiores_gastos': _largest(report),
    };
  }

  static List<Map<String, Object?>> _largest(PeriodReport report) => [
    for (final entry in report.entries.take(_maxEntries))
      {
        'data': '${entry.occurredOn}',
        'descricao': entry.description,
        'valor': _brl(entry.amount),
      },
  ];

  /// O que acontece com o dinheiro se a compra de [args] for feita.
  Map<String, Object?> canBuy(Map<String, Object?> args) {
    final times = ToolArgs.integer(args, 'parcelas') ?? 1;
    if (times < 1 || times > 72) {
      throw const ToolRefusal('"parcelas" vai de 1 a 72');
    }
    final money = ServerFinances.of(state).moneyOn(clock.today());
    final check = PurchaseCheck(
      money: money,
      price: Money.fromCents(ToolArgs.positiveCents(args, 'valor_centavos')),
      installments: times,
    );
    return {
      'resposta': _verdicts[check.verdict],
      'preco': _brl(check.price),
      if (check.isInstallment) 'parcela_por_mes': _brl(check.monthly),
      'saldo_agora': _brl(money.balance.amount),
      'saldo_depois_da_compra': _brl(check.balanceAfter),
      'falta_pagar_neste_mes': _brl(money.toPay),
      'sobra_depois_das_contas': _brl(check.afterBills),
      if (check.shortfall.isPositive)
        'faltaria_para_as_contas': _brl(check.shortfall),
      if (money.expectedIncome.isPositive)
        'salario_que_ainda_deve_entrar': _brl(money.expectedIncome),
      if (!money.balance.isInformed)
        'aviso':
            'a pessoa ainda não informou o saldo do banco: a conta é '
            'parcial, e isso precisa ser dito',
    };
  }

  /// Soma, média ou diferença de valores que já apareceram na conversa.
  /// Valor que não está em [known] é recusado: senão a ferramenta daria
  /// origem a um número inventado (RN-943).
  Map<String, Object?> calculate(Map<String, Object?> args, Set<int> known) {
    final values = _valuesOf(args, known);
    final total = values.fold(0, (sum, each) => sum + each);
    return switch (ToolArgs.required(args, 'conta')) {
      'soma' => {'soma': _cents(total)},
      'media' => {'media': _cents((total / values.length).round())},
      'diferenca' when values.length == 2 => {
        'diferenca': _cents(values.first - values.last),
        'percentual_do_segundo': ?Percent.of(
          Money.fromCents(values.first),
          Money.fromCents(values.last),
        ),
      },
      'diferenca' => throw const ToolRefusal('diferença é de dois valores'),
      _ => throw const ToolRefusal('"conta" é soma, media ou diferenca'),
    };
  }

  static List<int> _valuesOf(Map<String, Object?> args, Set<int> known) {
    final raw = args['valores_centavos'];
    final values = raw is List ? raw.whereType<int>().toList() : const <int>[];
    if (values.isEmpty || values.length > _maxValues) {
      throw const ToolRefusal(
        '"valores_centavos" é uma lista de 1 a 40 inteiros, em centavos',
      );
    }
    final unknown = values.where((each) => !known.contains(each.abs()));
    if (unknown.isEmpty) return values;
    throw ToolRefusal(
      'estes valores não apareceram no resumo nem nas ferramentas: '
      '${unknown.join(', ')}',
    );
  }

  static DayRange _rangeOf(Map<String, Object?> args, LocalDate today) {
    final month = ToolArgs.month(args, 'mes');
    if (month != null) {
      return month == today.budgetMonth
          ? DayRange.monthToDate(today)
          : DayRange.ofMonth(month);
    }
    final start = ToolArgs.date(args, 'de');
    if (start == null) return DayRange.weekEnding(today);
    final end = ToolArgs.date(args, 'ate') ?? today;
    final range = DayRange(start, end);
    if (range.length < 1 || range.length > _maxDays) {
      throw const ToolRefusal('o período vai de 1 a 400 dias, em ordem');
    }
    return range;
  }

  static Money _perDay(PeriodReport report, LocalDate today) {
    final range = report.range;
    final last = range.end.isAfter(today) ? today : range.end;
    final days = range.start.daysUntil(last) + 1;
    return Money.fromCents(report.spent.cash.cents ~/ (days < 1 ? 1 : days));
  }

  static Map<String, Object?> _change(CategoryChange change) => {
    'categoria': PiiRedactor.redact(change.name),
    'gasto': _brl(change.amount),
    'antes': _brl(change.before),
    'mudou': _brl(change.difference),
    if (change.isRelevant) 'vale_comentar': true,
  };

  static const Map<PurchaseVerdict, String> _verdicts = {
    PurchaseVerdict.fits: 'cabe, com as contas do mês cobertas',
    PurchaseVerdict.waitsForIncome:
        'só cabe contando com o salário que ainda não caiu: melhor esperar',
    PurchaseVerdict.leavesBillsShort:
        'não cabe: faltaria dinheiro para as contas do mês',
    PurchaseVerdict.notEnough: 'não cabe: é mais do que há no saldo',
  };

  static String _brl(Money amount) => MoneyFormat.brl(amount);

  static String _cents(int cents) => _brl(Money.fromCents(cents));
}
