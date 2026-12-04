import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/category_hints.dart';
import 'package:server/src/demo/nlp/category_matcher.dart';
import 'package:server/src/demo/nlp/payment_reader.dart';

/// O cadastro que o servidor manda junto da pergunta (categorias, cartões,
/// salários e dívidas), lido pela Juju de demonstração para achar os ids que
/// as ferramentas pedem.
final class DemoCatalog {
  /// Lê o cadastro em JSON, como o servidor o monta para a IA.
  new(Map<String, Object?> json)
    : _categories = _list(json['categorias']),
      _cards = _list(json['cartoes']),
      _salaries = _list(json['salarios']),
      _debts = _list(json['dividas']),
      _matcher = CategoryMatcher(_wordsOf(_list(json['categorias'])));

  final List<Map<String, Object?>> _categories;
  final List<Map<String, Object?>> _cards;
  final List<Map<String, Object?>> _salaries;
  final List<Map<String, Object?>> _debts;
  final CategoryMatcher _matcher;

  /// Palavras do próprio nome que não distinguem categoria nenhuma.
  static const _vagueNameWords = {'conta', 'outra', 'fixa', 'parcela'};

  /// O nome inteiro de cada categoria, as palavras próprias do nome
  /// ("saude" em "Saúde e farmácia") e as pistas do dia a dia.
  static List<CategoryWord> _wordsOf(List<Map<String, Object?>> categories) {
    final words = <CategoryWord>[];
    for (final category in categories) {
      final id = '${category['id']}';
      final name = '${category['nome']}';
      final plain = DemoText.plain(name);
      final own = plain.split(RegExp('[^a-z0-9]+')).where(_ownWord);
      for (final word in {plain, ...own, ...?CategoryHints.byId[id]}) {
        words.add((word: word, id: id, name: name));
      }
    }
    return words;
  }

  static bool _ownWord(String word) =>
      word.length > 3 && !_vagueNameWords.contains(word);

  static List<Map<String, Object?>> _list(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map) item.cast<String, Object?>(),
  ];

  /// A categoria e a palavra que a apontou, ou `null` sem pista nenhuma. Com
  /// mais de uma, vale a palavra mais longa: "conta de luz" diz mais que
  /// "luz".
  CategoryMention? categoryIn(String text) => _matcher.best(text);

  /// A última categoria citada: em "muda o Uber para lazer", é lazer.
  CategoryMention? lastCategoryIn(String text) =>
      _matcher.mentions(text).lastOrNull;

  /// Todas as categorias citadas, na ordem da frase.
  List<CategoryMention> categoriesIn(String text) => _matcher.mentions(text);

  /// "Outros", o destino de um gasto sem pista nenhuma.
  String get fallbackCategory =>
      _byId(_categories, 'other') == null ? '' : 'other';

  /// A forma de pagamento dita na frase, no vocabulário das ferramentas.
  String? paymentIn(String text) => PaymentReader.read(
    text,
    namedCard: _named(_cards, DemoText.plain(text)),
    firstCard: _cards.isEmpty ? null : '${_cards.first['id']}',
  );

  /// O id do salário de quem a frase cita ("o salário da Ana").
  String? salaryIn(String text) => _named(_salaries, DemoText.plain(text));

  /// A dívida citada pelo credor, ou a única que existe.
  ({String id, String creditor})? debtIn(String text) {
    final named = _debts
        .map((debt) => {...debt, 'nome': debt['credor']})
        .toList();
    final id = _named(named, DemoText.plain(text));
    if (id != null) return _debt(_byId(_debts, id)!);
    return _debts.length == 1 ? _debt(_debts.single) : null;
  }

  static ({String id, String creditor}) _debt(Map<String, Object?> debt) =>
      (id: '${debt['id']}', creditor: '${debt['credor']}');

  /// Os credores, para a Juju dizer quais dívidas existem.
  List<String> get creditors => [for (final d in _debts) '${d['credor']}'];

  /// O item cujo nome aparece na frase. Basta uma palavra própria do nome:
  /// "no Ipê" acha o "Cartão Ipê".
  static String? _named(List<Map<String, Object?>> items, String words) {
    final spoken = words.split(RegExp('[^a-z0-9]+')).toSet();
    for (final item in items) {
      final own = DemoText.plain('${item['nome']}')
          .split(RegExp('[^a-z0-9]+'))
          .where((word) => word.length > 2 && !_generic.contains(word));
      if (own.any(spoken.contains)) return '${item['id']}';
    }
    return null;
  }

  /// Palavras que todo cartão tem no nome e não distinguem nenhum.
  static const _generic = {'cartao', 'credito', 'banco'};

  static Map<String, Object?>? _byId(
    List<Map<String, Object?>> items,
    String id,
  ) => items.where((item) => item['id'] == id).firstOrNull;
}
