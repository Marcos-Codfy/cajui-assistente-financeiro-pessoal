import 'package:domain/src/calendar/budget_month.dart';
import 'package:meta/meta.dart';

/// "Paguei": liga um lançamento à conta do mês que ele pagou (RN-1133).
///
/// O dinheiro sai pelo lançamento, como qualquer gasto; isto só diz qual
/// conta deixou de estar em aberto. Cancelar o lançamento desfaz o
/// pagamento, e a conta volta para "falta pagar".
@immutable
final class BillPayment {
  /// Liga o lançamento [entryId] à conta [billId] de [month].
  const new({required this.billId, required this.month, required this.entryId});

  /// O identificador que o dízimo usa no lugar do de uma conta do plano.
  static const titheId = 'tithe';

  /// A linha de "Minhas contas", ou [titheId].
  final String billId;

  /// O mês da conta, que pode não ser o do pagamento: a de novembro paga em
  /// dezembro continua sendo a de novembro.
  final BudgetMonth month;

  /// O lançamento que pagou.
  final String entryId;
}
