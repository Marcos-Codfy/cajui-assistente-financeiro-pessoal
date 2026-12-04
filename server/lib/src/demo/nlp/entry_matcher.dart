import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/nlp/date_reader.dart';

/// Escolhe, entre os lançamentos do mês, o que a frase cita: "cancela o
/// mercado de ontem", "o de 45 era 54".
///
/// Cada lançamento ganha pontos pelo que bate com a frase — categoria ou
/// descrição (2), valor (3), data (1) — e vence o de maior pontuação (busca
/// gulosa pelo melhor candidato). No empate, o mais recente, porque a
/// listagem vem do mais novo ao mais antigo e "cancela o mercado" quase
/// sempre fala do último mercado.
final class EntryMatcher {
  /// Cria o buscador com o [catalog] da casa e o dia [today].
  const new(this.catalog, this.today);

  /// O cadastro, para reconhecer categorias citadas.
  final DemoCatalog catalog;

  /// Hoje, para "ontem" e "sexta passada".
  final LocalDate today;

  /// Se [reference] cita algo que aponte um lançamento específico.
  bool hasCue(String reference) =>
      catalog.categoriesIn(reference).isNotEmpty ||
      AmountExtractor.all(reference).isNotEmpty ||
      DateReader.read(reference, today) != null;

  /// O id do lançamento de [entries] que [reference] cita, ou `null` quando
  /// nada bate.
  String? pick(String reference, List<Map<Object?, Object?>> entries) {
    if (!hasCue(reference)) return null;
    String? best;
    var bestScore = 0;
    for (final entry in entries) {
      final score = _score(reference, entry);
      if (score > bestScore) (best, bestScore) = ('${entry['id']}', score);
    }
    return best;
  }

  int _score(String reference, Map<Object?, Object?> entry) {
    final category = DemoText.plain('${entry['categoria']}');
    final named =
        catalog
            .categoriesIn(reference)
            .any((c) => DemoText.plain(c.name) == category) ||
        DemoText.shares(reference, '${entry['descricao']}');
    final amounts = AmountExtractor.all(reference).map((a) => a.cents);
    final date = DateReader.read(reference, today);
    return (named ? 2 : 0) +
        (amounts.contains(entry['valor_centavos']) ? 3 : 0) +
        (date != null && DemoText.iso(date) == entry['data'] ? 1 : 0);
  }
}
