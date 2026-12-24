import 'dart:math' as math;

import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/intent_examples.dart';
import 'package:test/test.dart';

import 'corpus/fresh_test_set.dart';
import 'corpus/registry_phrases.dart';
import 'corpus/test_set.dart';
import 'corpus/validation_set.dart';

/// Trava contra vazamento: nenhuma frase de treino pode ser quase igual a
/// uma frase de validação ou de teste.
///
/// Mede o cosseno entre as contagens de pedaços de 3 letras das duas
/// frases. Acima de 0,8, a frase de treino é a mesma frase com outra
/// pontuação ou uma paráfrase muito próxima, e a avaliação deixaria de
/// medir se a Juju generaliza.
void main() {
  final heldOut = {
    for (final phrase in [
      ...validationSet,
      ...testSet,
      ...freshTestSet,
      ...registryValidationSet,
      ...registryTestSet,
    ])
      phrase.text: _trigrams(phrase.text),
  };
  // Só as frases da rodada 4 em diante. Das de antes, seis frases curtas
  // ("paguei o aluguel", "bom dia") já tinham par quase igual na validação
  // ou no teste; ficam registradas em `docs/demo-juju-nlp.md`, e não saem
  // do treino para o antes e o depois serem comparáveis.
  final train = [
    for (final MapEntry(key: intent, value: texts)
        in IntentExamples.byIntent.entries)
      ...texts.skip(IntentExamples.original[intent]!.length),
  ];

  test('nenhuma frase de treino é quase igual a uma frase avaliada', () {
    final leaks = [
      for (final text in train)
        for (final grams in heldOut.values)
          if (_cosine(_trigrams(text), grams) > 0.8) text,
    ];
    // Só a frase de treino aparece na falha: quem ajusta o treino não deve
    // ler as frases avaliadas.
    expect(leaks, isEmpty);
  });
}

Map<String, int> _trigrams(String text) {
  final plain =
      ' ${DemoText.plain(text).replaceAll(RegExp('[^a-z0-9]+'), ' ').trim()} ';
  final counts = <String, int>{};
  for (var i = 0; i + 3 <= plain.length; i++) {
    final gram = plain.substring(i, i + 3);
    counts[gram] = (counts[gram] ?? 0) + 1;
  }
  return counts;
}

double _cosine(Map<String, int> a, Map<String, int> b) {
  var dot = 0;
  a.forEach((gram, count) => dot += count * (b[gram] ?? 0));
  if (dot == 0) return 0;
  double norm(Map<String, int> v) =>
      math.sqrt(v.values.fold(0, (sum, c) => sum + c * c));
  return dot / (norm(a) * norm(b));
}
