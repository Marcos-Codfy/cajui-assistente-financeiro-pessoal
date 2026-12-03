import 'package:meta/meta.dart';

/// Os estados da tela dos nomes da casa (RN-1070). A tela faz `switch`
/// exaustivo sobre eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class HouseholdNamesState {
  const new();
}

/// A lista e o campo de incluir. Tudo o que a tela decide — se "Incluir"
/// acende, o que o apoio do campo diz — já vem respondido pelo domínio.
final class HouseholdNamesEditing extends HouseholdNamesState {
  /// Cria o estado com a lista e o que está digitado.
  const new({
    required this.names,
    required this.suggestions,
    required this.typed,
    required this.canAdd,
    required this.helper,
    required this.maxLength,
  });

  /// Os nomes guardados, na ordem em que entraram.
  final List<String> names;

  /// Os primeiros nomes que os salários do plano sugerem e ainda não estão
  /// na lista.
  final List<String> suggestions;

  /// O que está no campo agora.
  final String typed;

  /// Se o que está no campo pode entrar: com sobrenome, inédito e com
  /// espaço na lista.
  final bool canAdd;

  /// O apoio do campo: como escrever, ou por que "Incluir" está apagado.
  final String helper;

  /// Quantas letras cabem no campo.
  final int maxLength;
}
