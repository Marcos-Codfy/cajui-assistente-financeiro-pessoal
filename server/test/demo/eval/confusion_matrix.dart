import 'package:server/src/demo/demo_intent.dart';

/// A matriz de confusão dos pedidos e as medidas que saem dela.
///
/// Precisão de um pedido: das vezes em que o classificador o escolheu, quantas
/// estavam certas. Revocação: das frases que eram dele, quantas ele achou. F1
/// é a média harmônica das duas, e o F1 macro é a média do F1 de cada pedido,
/// para o pedido raro pesar o mesmo que o comum.
final class ConfusionMatrix {
  final _counts = <(DemoIntent, DemoIntent), int>{};

  /// Conta uma frase que era [actual] e foi lida como [predicted].
  void add(DemoIntent actual, DemoIntent predicted) =>
      _counts.update((actual, predicted), (n) => n + 1, ifAbsent: () => 1);

  /// Quantas frases era [actual] e foram lidas como [predicted].
  int count(DemoIntent actual, DemoIntent predicted) =>
      _counts[(actual, predicted)] ?? 0;

  /// Quantas frases foram contadas.
  int get total => _counts.values.fold(0, (sum, n) => sum + n);

  /// A fração de frases lidas certo.
  double get accuracy => total == 0
      ? 0
      : DemoIntent.values.fold(0, (sum, i) => sum + count(i, i)) / total;

  /// Os pedidos que aparecem nas frases, os únicos que entram no F1 macro.
  List<DemoIntent> get present => [
    for (final intent in DemoIntent.values)
      if (_support(intent) > 0) intent,
  ];

  int _support(DemoIntent actual) =>
      DemoIntent.values.fold(0, (sum, p) => sum + count(actual, p));

  int _chosen(DemoIntent predicted) =>
      DemoIntent.values.fold(0, (sum, a) => sum + count(a, predicted));

  /// A precisão de [intent]; 0 quando ele nunca foi escolhido.
  double precision(DemoIntent intent) {
    final chosen = _chosen(intent);
    return chosen == 0 ? 0 : count(intent, intent) / chosen;
  }

  /// A revocação de [intent]; 0 quando não há frase dele.
  double recall(DemoIntent intent) {
    final support = _support(intent);
    return support == 0 ? 0 : count(intent, intent) / support;
  }

  /// O F1 de [intent].
  double f1(DemoIntent intent) {
    final p = precision(intent);
    final r = recall(intent);
    return p + r == 0 ? 0 : 2 * p * r / (p + r);
  }

  /// A média do F1 dos pedidos presentes.
  double get macroF1 {
    final intents = present;
    if (intents.isEmpty) return 0;
    return intents.fold<double>(0, (sum, i) => sum + f1(i)) / intents.length;
  }

  /// A tabela por pedido e a matriz, em texto, para ler no terminal.
  String render() {
    final intents = present;
    final out = StringBuffer()
      ..writeln('pedido          prec   rev    F1    n');
    for (final intent in intents) {
      out.writeln(
        '${intent.name.padRight(14)} ${_pct(precision(intent))} '
        '${_pct(recall(intent))} ${_pct(f1(intent))} ${_support(intent)}',
      );
    }
    out
      ..writeln('matriz (linha = certo, coluna = lido):')
      ..writeln('${''.padRight(14)} ${intents.map(_short).join(' ')}');
    for (final actual in intents) {
      final row = intents.map((p) => '${count(actual, p)}'.padLeft(4));
      out.writeln('${_short(actual).padRight(14)} ${row.join(' ')}');
    }
    return out.toString();
  }

  static String _short(DemoIntent intent) =>
      intent.name.substring(0, 4).padLeft(4);

  static String _pct(double value) =>
      (value * 100).toStringAsFixed(1).padLeft(5);
}
