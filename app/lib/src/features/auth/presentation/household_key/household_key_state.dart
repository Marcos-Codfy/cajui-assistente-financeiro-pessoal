import 'package:meta/meta.dart';

/// Os estados da tela da chave de acesso. A tela faz `switch` exaustivo
/// sobre eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class HouseholdKeyState {
  const new();
}

/// Este app foi montado sem a chave: funciona sozinho, sem servidor, e não
/// há nada para mostrar nem copiar.
final class HouseholdKeyMissing extends HouseholdKeyState {
  /// Cria o estado sem chave.
  const new();
}

/// A chave existe. Ela nasce escondida, porque é a única tela do app que
/// exibe um segredo, e [shown] só vira verdade com um toque da pessoa.
final class HouseholdKeyAvailable extends HouseholdKeyState {
  /// Cria o estado com a chave [key], escondida ou à mostra.
  const new({required this.key, this.shown = false});

  /// A chave, para copiar ou mostrar.
  final String key;

  /// Se a chave está à mostra na tela.
  final bool shown;
}
