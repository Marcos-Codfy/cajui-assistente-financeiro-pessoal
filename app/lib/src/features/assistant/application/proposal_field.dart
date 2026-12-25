import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:meta/meta.dart';

/// Um dado da ficha que a pessoa completa ou corrige com um toque (RN-1202).
@immutable
final class ProposalField {
  /// Cria o campo.
  const new({
    required this.name,
    required this.label,
    required this.kind,
    this.value,
    this.options = const [],
  });

  /// Lê o campo de [json]; nulo quando o tipo é de um servidor mais novo.
  static ProposalField? read(Object? json) => switch (json) {
    {'campo': final String name, 'rotulo': final String label} =>
      switch (ProposalFieldKind.parse(json['tipo'])) {
        null => null,
        final kind => ProposalField(
          name: name,
          label: label,
          kind: kind,
          value: json['valor'],
          options: _options(json['opcoes']),
        ),
      },
    _ => null,
  };

  static List<({String value, String label})> _options(Object? json) => [
    if (json is List)
      for (final option in json)
        if (option case {
          'valor': final String value,
          'rotulo': final String label,
        })
          (value: value, label: label),
  ];

  /// O nome que volta ao servidor com o valor.
  final String name;

  /// O nome que a pessoa lê, igual ao da linha pronta.
  final String label;

  /// Como se preenche.
  final ProposalFieldKind kind;

  /// O valor cru que ele já tem: centavos, dia ou texto.
  final Object? value;

  /// As opções, no campo de escolha.
  final List<({String value, String label})> options;
}
