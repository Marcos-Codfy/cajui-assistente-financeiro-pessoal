import 'package:cajui/src/features/assistant/application/proposal_field.dart';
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
    this.tool,
    this.fields = const [],
    this.missing = const {},
  });

  /// Lê as propostas de uma resposta. O servidor de antes manda uma só, em
  /// `proposta`; o de agora, a lista com a ficha de cada uma.
  static List<AssistantProposal> readAll(Map<String, Object?> json) => [
    if (json['propostas'] case final List<Object?> all)
      for (final each in all) ?read(each)
    else
      ?read(json['proposta']),
  ];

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
        lines: [for (final line in lines) ?_line(line)],
        action: action,
        tool: json['ferramenta'] as String?,
        fields: [
          if (json['campos'] case final List<Object?> fields)
            for (final field in fields) ?ProposalField.read(field),
        ],
        missing: {
          if (json['faltando'] case final List<Object?> names)
            for (final name in names)
              if (name is String) name,
        },
      ),
    _ => null,
  };

  static ({String label, String value})? _line(Object? json) => switch (json) {
    {'rotulo': final String label, 'valor': final String value} => (
      label: label,
      value: value,
    ),
    _ => null,
  };

  /// A ferramenta que o servidor vai usar: diz o que desenhar na ficha.
  final String? tool;

  /// Os dados que se corrigem com um toque; vazio quando não há ficha.
  final List<ProposalField> fields;

  /// Os campos obrigatórios que ainda faltam, pelo nome.
  final Set<String> missing;

  /// Se já dá para confirmar.
  bool get isComplete => missing.isEmpty;

  /// O que está sendo cadastrado, em uma palavra: o nome do cartão, a conta.
  String get subject => lines.firstOrNull?.value ?? title;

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
