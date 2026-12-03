import 'package:meta/meta.dart';

/// Uma ficha do dízimo, já com o nome e a marca de escolhida: a tela só
/// desenha.
typedef TitheOption = ({int basisPoints, String label, bool selected});

/// Os estados da tela do dízimo. A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class TitheState {
  const new();
}

/// A pessoa escolhe. [saving] segura o segundo toque enquanto a escolha
/// anterior grava.
final class TitheChoosing extends TitheState {
  /// Cria o estado de escolha com as fichas [options].
  const new({required this.options, this.saving = false});

  /// As fichas, na ordem da tela.
  final List<TitheOption> options;

  /// Se uma escolha está sendo gravada.
  final bool saving;
}

/// Gravado. A tela fecha e "Minhas contas" já mostra o dízimo novo. As
/// fichas continuam na tela durante a saída: sumir com elas piscava o vazio.
final class TitheSaved extends TitheState {
  /// Cria o estado final, com as fichas que ficam à vista até a tela sair.
  const new({required this.options});

  /// As fichas, já com a escolha nova marcada.
  final List<TitheOption> options;
}
