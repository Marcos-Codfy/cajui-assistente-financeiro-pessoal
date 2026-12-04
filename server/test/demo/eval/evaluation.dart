import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/intent_classifier.dart';

import '../corpus/eval_house.dart';
import '../corpus/labeled_phrase.dart';
import 'confusion_matrix.dart';

/// Quem tira os campos de uma frase: valor, categoria, data, forma e alvo.
///
/// Recebe o pedido certo, e não o lido, para medir a leitura dos campos
/// separada da leitura do pedido.
typedef SlotReader = Map<String, Object?> Function(
  String text,
  DemoIntent intent,
);

/// O resultado de um classificador e de um leitor de campos sobre um
/// conjunto de frases.
final class Evaluation {
  new _(this.matrix, this.slots);

  /// Lê cada frase de [phrases] com [classifier] e [reader].
  factory run({
    required IntentClassifier classifier,
    required SlotReader reader,
    required List<LabeledPhrase> phrases,
  }) {
    final matrix = ConfusionMatrix();
    final slots = <String, (int, int)>{};
    for (final phrase in phrases) {
      final guess = classifier.classify(phrase.text, EvalHouse.catalog);
      matrix.add(phrase.intent, guess.intent);
      final read = reader(phrase.text, phrase.intent);
      _expected(phrase).forEach((name, want) {
        final (hit, total) = slots[name] ?? (0, 0);
        slots[name] = (hit + (read[name] == want ? 1 : 0), total + 1);
      });
    }
    return Evaluation._(matrix, slots);
  }

  /// A matriz de confusão dos pedidos.
  final ConfusionMatrix matrix;

  /// Por campo: acertos e total de frases que o diziam.
  final Map<String, (int, int)> slots;

  /// A fração de campos certos, somando todos.
  double get slotAccuracy {
    final hit = slots.values.fold(0, (sum, s) => sum + s.$1);
    final total = slots.values.fold(0, (sum, s) => sum + s.$2);
    return total == 0 ? 0 : hit / total;
  }

  static Map<String, Object> _expected(LabeledPhrase phrase) => {
    'amount': ?phrase.amount,
    'category': ?phrase.category,
    'date': ?phrase.date,
    'payment': ?phrase.payment,
    'target': ?phrase.target,
  };

  /// O resumo em texto, com o título [title].
  String render(String title) {
    final slotLines = [
      for (final MapEntry(key: name, value: (hit, total)) in slots.entries)
        '$name $hit/$total',
    ];
    return '== $title: ${matrix.total} frases, '
        'acurácia ${_pct(matrix.accuracy)}, F1 macro ${_pct(matrix.macroF1)}, '
        'campos ${_pct(slotAccuracy)} (${slotLines.join(', ')})\n'
        '${matrix.render()}';
  }

  static String _pct(double value) => '${(value * 100).toStringAsFixed(1)}%';
}
