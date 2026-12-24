import 'package:design_system/design_system.dart';

/// Uma linha da próxima fatura: o nome, um detalhe e o valor.
typedef InvoiceLine = ({String name, String? detail, int cents});

/// Um cartão inventado, com a fatura que fechou e a próxima.
///
/// O Cartão roxo fecha no dia 28 e vence no dia 5. A gallery vive no começo
/// de outubro: a fatura de setembro vence em 5 de outubro, e a próxima está
/// aberta. A geladeira é a mesma da tela de dívidas.
class CardSample {
  /// Cria o cartão.
  const new({
    required this.name,
    required this.skin,
    required this.closingDay,
    required this.dueDay,
    required this.limit,
    required this.closed,
    this.paid = 0,
    this.subscriptions = const [],
    this.installments = const [],
    this.purchases = const [],
    this.committed = 0,
  });

  /// O nome que a pessoa deu.
  final String name;

  /// A cor do banco.
  final CajuiCardSkin skin;

  /// O dia em que a fatura fecha.
  final int closingDay;

  /// O dia em que ela vence.
  final int dueDay;

  /// O limite.
  final int limit;

  /// O total da fatura que já fechou.
  final int closed;

  /// O que já foi pago dela.
  final int paid;

  /// As assinaturas da próxima fatura.
  final List<InvoiceLine> subscriptions;

  /// As parcelas da próxima fatura.
  final List<InvoiceLine> installments;

  /// As compras da próxima fatura.
  final List<InvoiceLine> purchases;

  /// As parcelas que vêm depois da próxima fatura.
  final int committed;

  /// "fecha dia 28 · vence dia 5".
  String get days => 'fecha dia $closingDay · vence dia $dueDay';

  /// O que falta pagar da fatura fechada.
  int get due => closed - paid;

  /// A soma das assinaturas, das parcelas e das compras.
  (int, int, int) get parts =>
      (_sum(subscriptions), _sum(installments), _sum(purchases));

  /// O que já está na próxima fatura.
  int get next {
    final (fixed, installed, bought) = parts;
    return fixed + installed + bought;
  }

  /// O que está tomado do limite: a fatura em aberto, a próxima e as
  /// parcelas que ainda vêm (RN-305).
  int get used => due + next + committed;

  static int _sum(List<InvoiceLine> lines) =>
      lines.fold(0, (sum, line) => sum + line.cents);

  /// O cartão com a fatura por pagar.
  static const purple = CardSample(
    name: 'Cartão roxo',
    skin: CajuiCardSkin.nubank,
    closingDay: 28,
    dueDay: 5,
    limit: 500000,
    closed: 124000,
    subscriptions: [(name: 'Fotos na nuvem', detail: null, cents: 1000)],
    installments: [
      (name: 'Geladeira', detail: 'parcela 4 de 10', cents: 15000),
    ],
    purchases: [
      (name: 'Mercado', detail: 'dia 2', cents: 17000),
      (name: 'Cinema', detail: 'dia 3 · lido da notificação', cents: 10000),
    ],
    committed: 90000,
  );

  /// O cartão com a fatura já paga.
  static const green = CardSample(
    name: 'Cartão verde',
    skin: CajuiCardSkin.picpay,
    closingDay: 10,
    dueDay: 17,
    limit: 200000,
    closed: 31000,
    paid: 31000,
    purchases: [(name: 'Farmácia', detail: 'dia 1', cents: 8600)],
  );

  /// O cartão roxo com parte da fatura paga.
  static const partial = CardSample(
    name: 'Cartão roxo',
    skin: CajuiCardSkin.nubank,
    closingDay: 28,
    dueDay: 5,
    limit: 500000,
    closed: 124000,
    paid: 40000,
    installments: [
      (name: 'Geladeira', detail: 'parcela 4 de 10', cents: 15000),
    ],
    committed: 90000,
  );

  /// Um cartão que ainda não teve compra.
  static const unused = CardSample(
    name: 'Cartão roxo',
    skin: CajuiCardSkin.nubank,
    closingDay: 28,
    dueDay: 5,
    limit: 500000,
    closed: 0,
  );

  /// O mesmo cartão roxo, com o tomado acima do limite.
  static const over = CardSample(
    name: 'Cartão roxo',
    skin: CajuiCardSkin.nubank,
    closingDay: 28,
    dueDay: 5,
    limit: 200000,
    closed: 124000,
    installments: [
      (name: 'Geladeira', detail: 'parcela 4 de 10', cents: 15000),
    ],
    committed: 90000,
  );
}
