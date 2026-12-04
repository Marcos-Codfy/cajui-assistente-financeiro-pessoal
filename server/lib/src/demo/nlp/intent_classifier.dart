import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';

/// O palpite de um classificador: o pedido e o quanto ele confia nele, de 0
/// a 1.
typedef IntentGuess = ({DemoIntent intent, double confidence});

/// A porta de quem lê o pedido da frase.
///
/// Existe para a Juju de demonstração não depender de um jeito só de ler: as
/// regras antigas e o classificador estatístico entram pela mesma porta, e a
/// avaliação compara os dois sobre as mesmas frases.
abstract interface class IntentClassifier {
  /// O pedido de [text], com o [catalog] da casa para reconhecer nomes.
  IntentGuess classify(String text, DemoCatalog catalog);
}
