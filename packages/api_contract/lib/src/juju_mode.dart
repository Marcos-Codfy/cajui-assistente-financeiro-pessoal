/// Como a Juju pensa: qual dos dois modelos de IA responde (RN-1209).
enum JujuMode {
  /// O de sempre: a conversa escrita no Pro, a falada no Flash.
  standard('padrao'),

  /// O modelo rápido em toda pergunta.
  flash('flash'),

  /// O modelo mais capaz em toda pergunta.
  pro('pro'),

  /// O servidor escolhe a cada pergunta, e a Juju troca se precisar.
  smart('inteligente');

  new(this.wire);

  /// O cabeçalho com que o app manda a escolha. É cabeçalho pelo mesmo motivo
  /// do das peças: o servidor de antes recusa campo que não conhece e ignora
  /// cabeçalho. Quando não vem, o app ainda não tem essa escolha.
  static const header = 'x-cajui-modo';

  /// Como o modo viaja.
  final String wire;

  /// O modo escrito como [wire]; `null` quando não existe.
  static JujuMode? parse(Object? wire) =>
      values.where((mode) => mode.wire == wire).firstOrNull;
}
