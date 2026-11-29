import 'package:server/src/demo/demo_text.dart';

/// O cadastro que o servidor manda junto da pergunta (categorias, cartões,
/// salários e dívidas), lido pela Juju de demonstração para achar os ids que
/// as ferramentas pedem.
final class DemoCatalog {
  /// Lê o cadastro em JSON, como o servidor o monta para a IA.
  new(Map<String, Object?> json)
    : _categories = _list(json['categorias']),
      _cards = _list(json['cartoes']),
      _salaries = _list(json['salarios']),
      _debts = _list(json['dividas']);

  final List<Map<String, Object?>> _categories;
  final List<Map<String, Object?>> _cards;
  final List<Map<String, Object?>> _salaries;
  final List<Map<String, Object?>> _debts;

  /// Palavras do dia a dia que apontam para cada categoria padrão. Uma
  /// categoria criada pela pessoa entra pelo próprio nome.
  static const _hints = <String, List<String>>{
    'groceries': ['supermercado', 'mercado', 'atacad', 'assai', 'carrefour'],
    'street-market': ['feira'],
    'butcher': ['acougue', 'carne', 'frango'],
    'bakery': ['padaria', 'pao '],
    'produce': ['hortifruti', 'sacolao', 'verdura', 'fruta'],
    'eating-out': [
      'restaurante',
      'lanche',
      'ifood',
      'pizza',
      'hamburguer',
      'almoco',
      'jantar',
      'delivery',
      'sorvete',
      'acai',
    ],
    'transport': [
      'uber',
      '99',
      'onibus',
      'gasolina',
      'combustivel',
      'posto',
      'taxi',
      'estacionamento',
      'metro',
      'passagem',
    ],
    'health': [
      'farmacia',
      'remedio',
      'drogaria',
      'medico',
      'consulta',
      'exame',
      'dentista',
    ],
    'subscriptions': [
      'assinatura',
      'netflix',
      'spotify',
      'streaming',
      'disney',
      'prime video',
    ],
    'leisure': [
      'cinema',
      'show',
      'bar ',
      'cerveja',
      'jogo',
      'viagem',
      'passeio',
      'presente',
      'roupa',
      'tenis',
    ],
    'home': ['limpeza', 'material', 'movel', 'moveis', 'utensilio'],
    'rent': ['aluguel'],
    'utilities': [
      'conta de luz',
      'luz',
      'agua',
      'internet',
      'energia',
      'gas',
      'telefone',
    ],
    'interest-and-fees': ['juros', 'tarifa', 'multa', 'anuidade'],
  };

  static List<Map<String, Object?>> _list(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map) item.cast<String, Object?>(),
  ];

  /// A categoria e a palavra que a apontou, ou `null` sem pista nenhuma.
  ({String id, String name, String word})? categoryIn(String text) {
    final words = ' ${DemoText.plain(text)} ';
    for (final category in _categories) {
      final name = DemoText.plain('${category['nome']}');
      if (name.length > 2 && words.contains(' $name')) {
        return _found(category, name.trim());
      }
    }
    for (final MapEntry(key: id, value: hints) in _hints.entries) {
      final hit = hints.where(words.contains).firstOrNull;
      final category = _byId(_categories, id);
      if (hit != null && category != null) return _found(category, hit.trim());
    }
    return null;
  }

  static ({String id, String name, String word}) _found(
    Map<String, Object?> category,
    String word,
  ) => (id: '${category['id']}', name: '${category['nome']}', word: word);

  /// "Outros", o destino de um gasto sem pista nenhuma.
  String get fallbackCategory =>
      _byId(_categories, 'other') == null ? '' : 'other';

  /// A forma de pagamento dita na frase, no vocabulário das ferramentas.
  String? paymentIn(String text) {
    final words = DemoText.plain(text);
    final card = _named(_cards, words);
    if (card != null) return card;
    if (RegExp('cartao|credito').hasMatch(words)) {
      return _cards.isEmpty ? null : '${_cards.first['id']}';
    }
    const plainForms = {
      'debito': 'debito',
      'dinheiro': 'dinheiro',
      'especie': 'dinheiro',
      'vale': 'vale',
      'boleto': 'boleto',
      'pix': 'pix',
    };
    for (final MapEntry(:key, :value) in plainForms.entries) {
      if (words.contains(key)) return value;
    }
    return null;
  }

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
