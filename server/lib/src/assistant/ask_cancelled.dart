/// A pergunta foi cancelada por quem perguntou: o laço para onde está. Não é
/// falha da IA, e não conta para o disjuntor.
final class AskCancelled implements Exception {
  /// Cria a exceção.
  const new();
}
