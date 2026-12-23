import 'package:domain/src/statements/merchant_brand.dart';

/// As palavras que identificam um lugar, para dizer se dois nomes podem ser o
/// mesmo: "Uber" e "UBER *TRIP" sim, "Uber" e "Drogaria São João" não.
abstract final class PlaceWords {
  /// Se [one] pode ser o mesmo lugar que algum de [others].
  ///
  /// Sem nome de um dos lados — "Compra no débito", "Pix" —, não há como
  /// dizer que é outro lugar, e a resposta é sim.
  static bool mayMatch(String one, Iterable<String> others) {
    final mine = _of(one);
    final theirs = {for (final other in others) ..._of(other)};
    if (mine.isEmpty || theirs.isEmpty) return true;
    return mine.intersection(theirs).isNotEmpty;
  }

  static Set<String> _of(String text) => {
    for (final word in MerchantBrand.keyOf(text).split(' '))
      if (word.length >= 3 && !_generic.contains(word)) word,
  };

  /// Palavras que o banco escreve em qualquer linha e não dizem o lugar.
  static const _generic = {
    'compra',
    'debito',
    'credito',
    'cartao',
    'pix',
    'enviado',
    'recebido',
    'pagamento',
    'transferencia',
    'transf',
    'gasto',
    'lancamento',
    'para',
    'com',
    'loja',
    'movimentacao',
  };
}
