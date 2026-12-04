import 'dart:io';

import 'package:server/src/demo/nlp/rule_intent_classifier.dart';
import 'package:test/test.dart';

import 'corpus/test_set.dart';
import 'corpus/train_set.dart';
import 'corpus/validation_set.dart';
import 'eval/baseline_slots.dart';
import 'eval/evaluation.dart';

/// A avaliação da Juju de demonstração sobre o conjunto rotulado.
///
/// Imprime acurácia, F1 macro, F1 por pedido, matriz de confusão e acerto
/// dos campos em treino e validação. O teste só roda com
/// `DEMO_EVAL_SPLIT=test`, uma vez, no fim das rodadas de ajuste:
/// `dart test test/demo/demo_eval_test.dart -r expanded`.
void main() {
  final splits = {'treino': trainSet, 'validação': validationSet};
  if (Platform.environment['DEMO_EVAL_SPLIT'] == 'test') {
    splits['teste'] = testSet;
  }

  for (final MapEntry(key: name, value: phrases) in splits.entries) {
    test('linha de base (regras) em $name', () {
      final run = Evaluation.run(
        classifier: const RuleIntentClassifier(),
        reader: baselineSlots,
        phrases: phrases,
      );
      // ignore: avoid_print, a avaliação existe para ser lida no terminal.
      print(run.render('regras / $name'));
      expect(run.matrix.total, phrases.length);
    });
  }
}
