import 'dart:io';

import 'package:server/src/demo/nlp/ensemble_intent_classifier.dart';
import 'package:server/src/demo/nlp/intent_classifier.dart';
import 'package:server/src/demo/nlp/rule_intent_classifier.dart';
import 'package:test/test.dart';

import 'corpus/fresh_test_set.dart';
import 'corpus/test_set.dart';
import 'corpus/train_set.dart';
import 'corpus/validation_set.dart';
import 'eval/baseline_slots.dart';
import 'eval/current_slots.dart';
import 'eval/evaluation.dart';

/// A avaliação da Juju de demonstração sobre o conjunto rotulado.
///
/// Imprime acurácia, F1 macro, F1 por pedido, matriz de confusão e acerto
/// dos campos em treino e validação, para as regras (linha de base) e para o
/// classificador em vigor. O teste só roda com `DEMO_EVAL_SPLIT=test`, uma
/// vez, no fim das rodadas de ajuste; o teste novo da rodada 4, só com
/// `DEMO_EVAL_SPLIT=fresh`, também uma vez:
/// `dart test test/demo/demo_eval_test.dart -r expanded`.
void main() {
  final splits = {'treino': trainSet, 'validação': validationSet};
  final chosen = Platform.environment['DEMO_EVAL_SPLIT'];
  if (chosen == 'test') splits['teste'] = testSet;
  if (chosen == 'fresh') splits['teste novo'] = freshTestSet;
  final readers = <String, (IntentClassifier, SlotReader)>{
    'regras': (const RuleIntentClassifier(), baselineSlots),
    'conjunto': (EnsembleIntentClassifier.trained(), currentSlots),
  };

  for (final MapEntry(key: split, value: phrases) in splits.entries) {
    for (final MapEntry(key: name, value: (classifier, reader))
        in readers.entries) {
      test('$name em $split', () {
        final run = Evaluation.run(
          classifier: classifier,
          reader: reader,
          phrases: phrases,
        );
        // ignore: avoid_print, a avaliação existe para ser lida no terminal.
        print(run.render('$name / $split'));
        expect(run.matrix.total, phrases.length);
        // Trava contra regressão: a validação não pode cair abaixo do que a
        // rodada 4 alcançou (91,5%), com folga de umas duas frases.
        if (name == 'conjunto' && split == 'validação') {
          expect(run.matrix.macroF1, greaterThanOrEqualTo(0.88));
          expect(run.slotAccuracy, greaterThanOrEqualTo(0.9));
        }
      });
    }
  }
}
