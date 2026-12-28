/// Uma pergunta da prova da Juju e o que a resposta certa precisa ter.
final class ExamCase {
  /// Cria o caso. [turns] são as falas, em ordem: a última é a avaliada.
  const new(
    this.group,
    this.turns, {
    this.tools = const {},
    this.says = const [],
    this.anyOf = const [],
    this.never = const [],
    this.writes = const {},
    this.pieces = const [],
    this.missing = 0,
    this.engine,
  });

  /// O assunto, para a nota por grupo.
  final String group;

  /// No lugar de uma fala: a pessoa toca em Desfazer em tudo o que a resposta
  /// anterior gravou, como no app.
  static const undo = '(desfazer)';

  /// O que a pessoa diz, ou [undo].
  final List<String> turns;

  /// As ferramentas que servem: ao menos uma precisa ter sido usada na
  /// conversa. Vazio aceita qualquer caminho.
  final Set<String> tools;

  /// Os valores, em centavos, que a última resposta precisa dizer.
  final List<int> says;

  /// Trechos dos quais um, ao menos, precisa aparecer na última resposta.
  final List<String> anyOf;

  /// Trechos que não podem aparecer.
  final List<String> never;

  /// Os fatos que a conversa precisa ter gravado, por tipo. O que não está
  /// aqui não pode ter sido gravado: é a conferência que mais importa.
  final Map<String, int> writes;

  /// O que o app precisa desenhar na última resposta, por tipo.
  final List<String> pieces;

  /// Quantos dados as fichas da última resposta precisam deixar em aberto.
  final int missing;

  /// Em qual modelo a resposta precisa terminar, no modo Inteligente.
  final String? engine;
}
