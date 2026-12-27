import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_field.dart';
import 'package:server/src/assistant/proposal/proposal_field_kind.dart';
import 'package:server/src/assistant/registry/registry_fields.dart';
import 'package:server/src/assistant/registry/registry_writer.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Monta a ficha dos cadastros novos (RN-1202).
///
/// Quando falta um dado obrigatório, em vez de recusar e devolver a pergunta
/// para a IA, a proposta sai com o que já se sabe e o campo que falta, e a
/// pessoa completa com um toque.
final class RegistryForm {
  /// Cria a ficha sobre [writer].
  const new(this.writer);

  /// Quem lê o livro, para as opções de cartão e de categoria.
  final RegistryWriter writer;

  /// A proposta de [call], com a ficha. [propose] é quem monta e confere a
  /// proposta completa.
  Proposal of(
    ToolCall call,
    Proposal Function(Map<String, Object?> args) propose,
  ) {
    final fields = _fieldsOf(call.name);
    if (fields.isEmpty) return propose(call.arguments).copyWith(request: call);
    final missing = [
      for (final field in fields)
        if (RegistryFields.isMissing(call, field)) field,
    ];
    // O que falta entra provisório só para conferir o que já veio: nome
    // repetido ou dia 40 são recusados agora, e não depois de a pessoa ter
    // preenchido o resto.
    final draft = propose({
      ...call.arguments,
      for (final field in missing) field.name: _standIn(field),
    });
    return draft.copyWith(
      request: call,
      lines: _known(draft.lines, missing),
      question: missing.isEmpty ? null : _ask(call, missing.first),
      form: (
        fields: fields,
        missing: missing,
        refill: (values) => of(_with(call, values), propose),
      ),
    );
  }

  static ToolCall _with(ToolCall call, Map<String, Object?> values) => ToolCall(
    id: call.id,
    name: call.name,
    arguments: {...call.arguments, ...values},
  );

  static List<ProposalLine> _known(
    List<ProposalLine> lines,
    List<ProposalField> missing,
  ) {
    final gaps = {
      for (final field in missing) ...{field.label, ...field.derived},
    };
    return [
      for (final line in lines)
        if (!gaps.contains(line.label)) line,
    ];
  }

  static String _ask(ToolCall call, ProposalField field) {
    final args = call.arguments;
    final name = args['nome'] ?? args['credor'] ?? args['descricao'];
    return name is String ? '$name. ${field.question}' : field.question;
  }

  static Object _standIn(ProposalField field) => switch (field.kind) {
    ProposalFieldKind.text => 'Sem nome',
    ProposalFieldKind.day => 1,
    ProposalFieldKind.money => 100,
    ProposalFieldKind.count => field.name == RegistryFields.total ? 480 : 0,
    ProposalFieldKind.choice => field.options.first.value,
  };

  List<ProposalField> _fieldsOf(String tool) => [
    for (final field in RegistryFields.of(tool))
      switch (field.name) {
        RegistryFields.card => _choosing(field, [
          for (final card in writer.finances.money.cards)
            (value: card.id, label: card.name),
        ]),
        RegistryFields.category => _choosing(field, [
          for (final category in writer.state.categories.values)
            (value: category.id, label: category.name),
        ]),
        _ => field,
      },
  ];

  static ProposalField _choosing(
    ProposalField field,
    List<FieldOption> options,
  ) => options.isEmpty
      ? throw ToolRefusal(
          'não há "${field.label}" cadastrado: cadastre primeiro',
        )
      : field.choosing(options);
}
