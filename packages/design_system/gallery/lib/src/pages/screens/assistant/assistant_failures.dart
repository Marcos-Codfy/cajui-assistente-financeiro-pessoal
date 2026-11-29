import 'package:gallery/src/pages/screens/assistant/juju_failure.dart';

/// As falhas da conversa, com o texto do catálogo de erros no contexto do
/// assistente, já preenchido. Ficam dentro da conversa, logo abaixo da
/// pergunta que falhou: o resto do app não depende da IA.
abstract final class AssistantFailures {
  /// `E-AI-01`: a IA não respondeu, ou está fora do ar.
  static const aiDown = JujuFailure(
    'O assistente está fora do ar. Seus números continuam no painel, e '
    'lançar funciona normalmente.',
    retry: 'Perguntar de novo',
  );

  /// `E-AI-02`: o serviço pediu uma pausa. Sem saída: perguntar de novo
  /// agora só repetiria a recusa.
  static const rateLimited = JujuFailure(
    'Muitas perguntas em pouco tempo. O serviço de IA pediu uma pausa; dá '
    'para perguntar de novo em 40 segundos.',
  );

  /// `E-AI-03`: o teto mensal de uso da IA. As saídas do catálogo levam aos
  /// Ajustes, e na conversa só vale a que tem "de novo": nenhuma.
  static const outOfTokens = JujuFailure(
    'O uso da IA chegou ao teto de outubro. A classificação segue pelas '
    'regras locais, e a conversa volta no dia 1º.',
  );

  /// `E-NET-01`: a conversa só existe com rede.
  static const offline = JujuFailure(
    'Sem conexão agora. O assistente só funciona com internet, porque a '
    'resposta vem do servidor. Seus números continuam no painel.',
    retry: 'Tentar de novo',
  );
}
