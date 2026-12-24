import 'package:gallery/src/pages/screens/shared/sample_calendar.dart';

/// Uma dívida inventada, paga à parte dos cartões.
///
/// O empréstimo é a mesma conta "Banco Sol" que o Início e o Meu dinheiro
/// cobram em outubro: a 7ª parcela de 10, em aberto.
class DebtSample {
  /// Cria a dívida.
  const new({
    required this.creditor,
    required this.kind,
    required this.perMonth,
    required this.total,
    required this.paid,
    required this.dueDay,
  });

  /// Para quem se deve.
  final String creditor;

  /// O tipo, como a pessoa o chama.
  final String kind;

  /// O valor de cada parcela.
  final int perMonth;

  /// Quantas parcelas ao todo.
  final int total;

  /// Quantas já foram pagas.
  final int paid;

  /// O dia em que vence.
  final int dueDay;

  /// O que falta quando [done] parcelas já foram pagas.
  int owedAfter(int done) => (total - done) * perMonth;

  /// Quanto ainda falta.
  int get owed => owedAfter(paid);

  /// O mês da última parcela, com a próxima vencendo em outubro.
  String get endsIn => SampleCalendar.after(total - paid - 1);

  /// Em quantos pagamentos acaba, pondo [extra] a mais por mês.
  int paymentsWith(int extra) => (owed / (perMonth + extra)).ceil();

  /// O empréstimo em aberto.
  static const loan = DebtSample(
    creditor: 'Banco Sol',
    kind: 'Empréstimo ou carnê',
    perMonth: 21200,
    total: 10,
    paid: 6,
    dueDay: 25,
  );

  /// O carnê que já acabou.
  static const phone = DebtSample(
    creditor: 'Carnê do celular',
    kind: 'Empréstimo ou carnê',
    perMonth: 12000,
    total: 10,
    paid: 10,
    dueDay: 15,
  );
}
