import 'package:server/src/demo/demo_intent.dart';

/// Uma frase do conjunto de avaliação, com o pedido e os campos esperados.
///
/// Campo `null` não é avaliado: "gastei 12" não diz a categoria, e não faz
/// sentido cobrar uma. O alvo é o id do lançamento antigo que a frase cita,
/// entre os de `EvalHouse.entries`.
final class LabeledPhrase {
  /// Cria a frase rotulada.
  const new(
    this.text,
    this.intent, {
    this.amount,
    this.category,
    this.date,
    this.payment,
    this.target,
  });

  /// O que a pessoa escreveu.
  final String text;

  /// O pedido certo.
  final DemoIntent intent;

  /// O valor em centavos.
  final int? amount;

  /// O id da categoria.
  final String? category;

  /// A data, AAAA-MM-DD.
  final String? date;

  /// A forma de pagamento, no vocabulário das ferramentas.
  final String? payment;

  /// O id do lançamento que a frase quer mexer.
  final String? target;
}
