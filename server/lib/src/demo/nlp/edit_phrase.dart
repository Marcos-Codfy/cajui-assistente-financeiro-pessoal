import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';

/// Separa, num pedido de mudança, o que aponta o lançamento antigo do que
/// diz o valor novo.
///
/// Em "o de 45 era 54", "o de 45" é o alvo e "era 54" é a mudança; em "muda
/// o Uber para lazer", o alvo é o Uber e a mudança é a última categoria
/// citada. Sem essa separação, o 45 viraria o valor novo.
abstract final class EditPhrase {
  static final _pivot = RegExp(
    r'\b(era|eram|foi|foram|virou|na verdade|na real|na vdd|o certo e'
    r'|certo e|corrige pra|corrige para)\b',
  );

  /// O alvo e a mudança de [text] para o pedido [intent]. Pedido que não
  /// mexe em lançamento antigo não tem alvo: a frase inteira é a mudança.
  static ({String target, String change}) split(
    String text,
    DemoIntent intent,
    DemoCatalog catalog,
  ) {
    final plain = DemoText.plain(text);
    final at = switch (intent) {
      DemoIntent.cancel => plain.length,
      DemoIntent.correct => _pivot.firstMatch(plain)?.start,
      DemoIntent.recategorize => catalog.lastCategoryIn(plain)?.start,
      _ => -1,
    };
    if (at == -1) return (target: '', change: text);
    return at == null ? (target: '', change: plain) : _at(plain, at);
  }

  static ({String target, String change}) _at(String plain, int at) =>
      (target: plain.substring(0, at), change: plain.substring(at));
}
