/// Em que pé está a conversa por voz com a Juju (06/12/2026).
///
/// Todos os estados guardam a última pergunta e a última resposta: a
/// legenda embaixo do orbe não some quando a vez muda.
sealed class VoiceTalkState {
  const new({this.question, this.reply});

  /// A última pergunta entendida.
  final String? question;

  /// O texto da última resposta.
  final String? reply;
}

/// Abrindo: pedindo o microfone e carregando a voz.
final class VoiceTalkStarting extends VoiceTalkState {
  /// Cria o começo.
  const new();
}

/// Ouvindo a pessoa.
final class VoiceTalkListening extends VoiceTalkState {
  /// Cria a escuta.
  const new({this.heard = '', this.level = 0, super.question, super.reply});

  /// O que já foi entendido enquanto a pessoa fala.
  final String heard;

  /// O volume da voz, de 0 a 1.
  final double level;

  /// A mesma escuta com outro volume ou outro texto.
  VoiceTalkListening copyWith({String? heard, double? level}) =>
      VoiceTalkListening(
        heard: heard ?? this.heard,
        level: level ?? this.level,
        question: question,
        reply: reply,
      );
}

/// A pergunta foi para a Juju, e a resposta ainda não chegou.
final class VoiceTalkThinking extends VoiceTalkState {
  /// Cria a espera.
  const new({required String super.question});
}

/// A Juju está falando a resposta.
final class VoiceTalkSpeaking extends VoiceTalkState {
  /// Cria a fala.
  const new({
    required String super.question,
    required String super.reply,
    this.level = 0,
    this.saying,
  });

  /// O volume da voz dela agora, de 0 a 1 (BL-143). Zero enquanto o
  /// aparelho não mede: o orbe imita uma voz sozinho.
  final double level;

  /// A frase que ela está dizendo agora, quando se sabe qual (BL-143).
  final String? saying;

  /// A mesma fala com as partes dadas trocadas.
  VoiceTalkSpeaking copyWith({String? reply, double? level, String? saying}) =>
      VoiceTalkSpeaking(
        question: question!,
        reply: reply ?? this.reply!,
        level: level ?? this.level,
        saying: saying ?? this.saying,
      );
}

/// Parada: pela pessoa, ou porque o reconhecedor ou a resposta falharam.
final class VoiceTalkPaused extends VoiceTalkState {
  /// Cria a pausa. [problem] é a frase do que deu errado, se deu.
  const new({this.problem, super.question, super.reply});

  /// O que deu errado, em palavras para a pessoa, ou `null` na pausa
  /// pedida.
  final String? problem;
}

/// Sem o microfone, não há conversa por voz.
final class VoiceTalkDenied extends VoiceTalkState {
  /// Cria a recusa.
  const new();
}

/// A conversa terminou: a tela fecha. [bySilence] quando ninguém falou
/// duas vezes seguidas.
final class VoiceTalkEnded extends VoiceTalkState {
  /// Cria o fim.
  const new({this.bySilence = false});

  /// Se terminou porque ninguém falou.
  final bool bySilence;
}
