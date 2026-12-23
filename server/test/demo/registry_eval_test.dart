import 'dart:io';

import 'package:server/src/demo/nlp/ensemble_intent_classifier.dart';
import 'package:test/test.dart';

import 'corpus/registry_house.dart';
import 'corpus/registry_phrases.dart';
import 'eval/confusion_matrix.dart';

/// A avaliação dos pedidos de cadastro. A validação roda sempre; o teste, só
/// com `DEMO_EVAL_SPLIT=registry`.
void main() {
  final splits = {'validação': registryValidationSet};
  if (Platform.environment['DEMO_EVAL_SPLIT'] == 'registry') {
    splits['teste'] = registryTestSet;
  }
  final classifier = EnsembleIntentClassifier.trained();

  for (final MapEntry(key: split, value: phrases) in splits.entries) {
    test('os pedidos de cadastro em $split', () {
      final matrix = ConfusionMatrix();
      final missed = <String>[];
      for (final phrase in phrases) {
        final guess = classifier.classify(phrase.text, registryCatalog);
        matrix.add(phrase.intent, guess.intent);
        if (guess.intent != phrase.intent) {
          missed.add('${phrase.text}: ${guess.intent.name}');
        }
      }
      // ignore: avoid_print, a avaliação existe para ser lida no terminal.
      print(
        '== cadastro / $split: ${matrix.total} frases, '
        'acurácia ${(matrix.accuracy * 100).toStringAsFixed(1)}%, '
        'F1 macro ${(matrix.macroF1 * 100).toStringAsFixed(1)}%\n'
        '${split == 'validação' ? missed.join('\n') : ''}',
      );
      if (split == 'validação') {
        expect(matrix.accuracy, greaterThanOrEqualTo(0.88));
      }
    });
  }
}
