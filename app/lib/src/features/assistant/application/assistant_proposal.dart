import 'package:meta/meta.dart';

/// O que a Juju entendeu e ainda **não gravou**: um cadastro a guardar, a
/// corrigir ou a apagar. Quem grava é o sim da pessoa (RN-1170).
@immutable
final class AssistantProposal {
  /// Cria a proposta.
  const new({
    required this.id,
    required this.title,
    required this.lines,
    required this.action,
  });

  /// Lê a proposta da resposta do servidor; nulo quando não há nenhuma.
  static AssistantProposal? read(Object? json) => switch (json) {
    {
      'id': final String id,
      'titulo': final String title,
      'linhas': final List<Object?> lines,
      'acao': final String action,
    } =>
      AssistantProposal(
        id: id,
        title: title,
        lines: [
          for (final line in lines)
            if (line case {
              'rotulo': final String label,
              'valor': final String value,
            })
              (label: label, value: value),
        ],
        action: action,
      ),
    _ => null,
  };

  /// O id que o sim leva de volta, para valer só para esta proposta.
  final String id;

  /// O título do cartão, como "Cartão novo".
  final String title;

  /// O que vai ser gravado, linha a linha.
  final List<({String label, String value})> lines;

  /// `guardar`, `corrigir` ou `apagar`.
  final String action;

  /// Se o sim apaga alguma coisa.
  bool get isRemoval => action == 'apagar';
}
