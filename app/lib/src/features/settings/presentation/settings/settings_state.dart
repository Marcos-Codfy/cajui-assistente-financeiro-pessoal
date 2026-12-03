import 'package:meta/meta.dart';

/// Os estados da tela de Ajustes. A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class SettingsState {
  const new();
}

/// As escolhas em vigor, prontas para desenhar. Valem na hora: não há botão
/// de salvar.
final class SettingsReady extends SettingsState {
  /// Cria o estado com as escolhas em vigor.
  const new({
    required this.isPhone,
    required this.darkTheme,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.householdNamesCount,
  });

  /// Se este aparelho tem livro próprio — o celular. Na consulta pela web,
  /// que só lê, a chave de acesso e os nomes da casa não aparecem, e no lugar
  /// deles fica o "Sair" (ADR-027, RN-906).
  final bool isPhone;

  /// Se o tema escuro está ligado.
  final bool darkTheme;

  /// Se os sons estão ligados.
  final bool soundEnabled;

  /// Se a vibração está ligada.
  final bool hapticsEnabled;

  /// Quantos nomes da casa estão guardados (RN-1070).
  final int householdNamesCount;
}
