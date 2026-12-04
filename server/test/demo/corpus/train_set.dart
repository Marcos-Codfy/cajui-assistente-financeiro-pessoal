import 'package:server/src/demo/nlp/intent_examples.dart';

import 'labeled_phrase.dart';

/// A parte TREINO, a mesma que o classificador aprende ao subir, como frases
/// rotuladas. Só o pedido é rotulado: os campos se medem na validação e no
/// teste.
final List<LabeledPhrase> trainSet = [
  for (final MapEntry(key: intent, value: texts)
      in IntentExamples.byIntent.entries)
    for (final text in texts) LabeledPhrase(text, intent),
];
