/// Como está o dinheiro do mês, em uma palavra (RN-1137).
enum MoneyMood {
  /// O saldo cobre tudo o que falta pagar.
  calm,

  /// Cobre só com o que ainda deve entrar no mês.
  attention,

  /// Não cobre nem com o que ainda deve entrar.
  tight,
}
