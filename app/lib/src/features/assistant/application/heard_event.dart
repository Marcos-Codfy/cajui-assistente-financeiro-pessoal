/// O que o ouvido da conversa por voz percebeu (06/12/2026).
sealed class HeardEvent {
  const new();
}

/// O volume da voz agora, de 0 (silêncio) a 1 (alto): o orbe pulsa com ele.
final class HeardLevel extends HeardEvent {
  /// Cria o volume.
  const new(this.level);

  /// De 0 a 1.
  final double level;
}

/// O texto enquanto a pessoa ainda fala: muda a cada palavra.
final class HeardPartial extends HeardEvent {
  /// Cria o texto parcial.
  const new(this.text);

  /// O que foi entendido até aqui.
  final String text;
}

/// A frase terminou, e isto foi o que se entendeu.
final class HeardFinal extends HeardEvent {
  /// Cria a frase.
  const new(this.text);

  /// A frase inteira.
  final String text;
}

/// A escuta terminou sem ninguém falar.
final class HeardNothing extends HeardEvent {
  /// Cria o silêncio.
  const new();
}

/// O reconhecedor falhou (sem rede, ocupado, sem permissão).
final class HeardFailed extends HeardEvent {
  /// Cria a falha.
  const new();
}
