/// Qual dos dois modelos escreveu a resposta (RN-1211).
enum JujuEngine {
  /// O rápido.
  flash('flash'),

  /// O mais capaz.
  pro('pro');

  new(this.wire);

  /// Como viaja.
  final String wire;

  /// O modelo escrito como [wire]; `null` quando não existe.
  static JujuEngine? parse(Object? wire) =>
      values.where((engine) => engine.wire == wire).firstOrNull;
}
