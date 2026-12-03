import 'package:cajui/src/features/settings/presentation/help/widgets/help_topics.dart';
import 'package:meta/meta.dart';

/// Os estados da tela "Como o Cajui conta". Por ora há um só: o texto não
/// depende de nada que carregue. Continua selado para a tela fazer `switch`
/// exaustivo quando surgir outro (ADR-002).
@immutable
sealed class HelpState {
  const new();
}

/// Os assuntos prontos para ler, na ordem do Painel.
final class HelpReady extends HelpState {
  /// Cria o estado com a introdução [intro] e os assuntos [topics].
  const new({required this.intro, required this.topics});

  /// A frase que abre a tela.
  final String intro;

  /// Cada assunto: um título e a explicação.
  final List<HelpTopic> topics;
}
