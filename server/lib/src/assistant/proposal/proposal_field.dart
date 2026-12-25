import 'package:meta/meta.dart';
import 'package:server/src/assistant/proposal/proposal_field_kind.dart';

/// Uma opção de um campo de escolha: o que viaja e o que a pessoa lê.
typedef FieldOption = ({String value, String label});

/// Um dado da ficha que a pessoa completa ou corrige com um toque (RN-1202).
@immutable
final class ProposalField {
  /// Cria o campo.
  const new({
    required this.name,
    required this.label,
    required this.kind,
    required this.question,
    this.options = const [],
    this.derived = const {},
  });

  /// O nome do argumento na ferramenta.
  final String name;

  /// O rótulo, igual ao da linha pronta: é por ele que o app junta os dois.
  final String label;

  /// Como se preenche.
  final ProposalFieldKind kind;

  /// O que a Juju pergunta quando ele falta.
  final String question;

  /// As opções, no campo de escolha.
  final List<FieldOption> options;

  /// As linhas calculadas a partir dele: sem ele, sairiam inventadas.
  final Set<String> derived;

  /// O mesmo campo com [options].
  ProposalField choosing(List<FieldOption> options) => ProposalField(
    name: name,
    label: label,
    kind: kind,
    question: question,
    options: options,
    derived: derived,
  );

  /// Se [value] serve para este campo. O app só manda o que cabe; a
  /// conferência existe porque o pedido vem de fora.
  bool accepts(Object? value) => switch (kind) {
    ProposalFieldKind.text => value is String && value.trim().isNotEmpty,
    ProposalFieldKind.day => value is int && value >= 1 && value <= 31,
    ProposalFieldKind.money => value is int && value > 0,
    ProposalFieldKind.count => value is int && value >= 0,
    ProposalFieldKind.choice => options.any((each) => each.value == value),
  };

  /// O campo como vai para o app, com o [value] que já tem.
  Map<String, Object?> toJson(Object? value) => {
    'campo': name,
    'rotulo': label,
    'tipo': kind.wire,
    'valor': ?value,
    if (options.isNotEmpty)
      'opcoes': [
        for (final option in options)
          {'valor': option.value, 'rotulo': option.label},
      ],
  };
}
