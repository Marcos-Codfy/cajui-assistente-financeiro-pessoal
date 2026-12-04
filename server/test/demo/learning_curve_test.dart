import 'dart:io';
import 'dart:math';

import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/ensemble_intent_classifier.dart';
import 'package:server/src/demo/nlp/intent_examples.dart';
import 'package:test/test.dart';

import 'corpus/labeled_phrase.dart';
import 'corpus/validation_set.dart';
import 'eval/current_slots.dart';
import 'eval/evaluation.dart';

/// A curva por tamanho do treino: o mesmo classificador treinado com 25%,
/// 50%, 75% e 100% das frases de cada pedido, medido no treino que viu e na
/// validação.
///
/// As frases são sorteadas com 5 sementes fixas e o resultado é a média,
/// para a curva não depender de quais frases caíram na parte pequena. Só
/// roda com `DEMO_EVAL_CURVE=1`:
/// `DEMO_EVAL_CURVE=1 dart test test/demo/learning_curve_test.dart -r expanded`.
void main() {
  final run = Platform.environment['DEMO_EVAL_CURVE'] == '1';
  test('curva por tamanho do treino', skip: !run, () {
    for (final share in [0.25, 0.5, 0.75, 1.0]) {
      final (size, train, validation) = _average(share);
      // ignore: avoid_print, a curva existe para ser lida no terminal.
      print(
        '${(share * 100).round()}%: $size frases, '
        'treino ${_pct(train)}, validação ${_pct(validation)}',
      );
    }
  });
}

(int, double, double) _average(double share) {
  const seeds = 5;
  var size = 0;
  var train = 0.0;
  var validation = 0.0;
  for (var seed = 0; seed < seeds; seed++) {
    final part = _sample(share, Random(seed));
    final classifier = EnsembleIntentClassifier.trained(examples: part);
    size = part.values.fold(0, (sum, texts) => sum + texts.length);
    train += _f1(classifier, [
      for (final MapEntry(key: intent, value: texts) in part.entries)
        for (final text in texts) LabeledPhrase(text, intent),
    ]);
    validation += _f1(classifier, validationSet);
  }
  return (size, train / seeds, validation / seeds);
}

Map<DemoIntent, List<String>> _sample(double share, Random random) => {
  for (final MapEntry(key: intent, value: texts)
      in IntentExamples.byIntent.entries)
    intent: ([
      ...texts,
    ]..shuffle(random)).take((texts.length * share).ceil()).toList(),
};

double _f1(EnsembleIntentClassifier classifier, List<LabeledPhrase> phrases) =>
    Evaluation.run(
      classifier: classifier,
      reader: currentSlots,
      phrases: phrases,
    ).matrix.macroF1;

String _pct(double value) => '${(value * 100).toStringAsFixed(1)}%';
