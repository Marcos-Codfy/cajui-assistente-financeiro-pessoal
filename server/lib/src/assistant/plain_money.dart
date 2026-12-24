import 'package:domain/domain.dart';

/// O valor como a Juju o escreve e fala: "R$ 12,50", com espaço comum. O do
/// formatador da tela é o que não quebra linha, e o leitor de voz tropeça
/// nele.
abstract final class PlainMoney {
  /// [amount] por escrito.
  static String of(Money amount) =>
      MoneyFormat.brl(amount).replaceAll(MoneyFormat.nbsp, ' ');
}
