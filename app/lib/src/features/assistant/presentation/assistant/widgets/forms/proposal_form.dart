import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/proposal_field.dart';
import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/field_editor.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/form_preview.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_answers.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Um cadastro na conversa, que se completa e se corrige com toques
/// (RN-1202). O primeiro dado que falta já abre pronto para escolher.
class ProposalForm extends StatefulWidget {
  /// Cria a ficha de [proposal].
  const new(
    this.proposal, {
    required this.answers,
    this.isFramed = true,
    super.key,
  });

  /// O que a Juju entendeu.
  final AssistantProposal proposal;

  /// O que fazer com cada toque.
  final ProposalAnswers answers;

  /// Se é um cartão sozinho; dentro da lista de vários, não.
  final bool isFramed;

  @override
  State<ProposalForm> createState() => _ProposalFormState();
}

class _ProposalFormState extends State<ProposalForm> {
  static const _none = '';

  /// Os valores calculados que cabem em meia linha.
  static const _narrow = 14;

  /// O campo que a pessoa abriu; nulo segue o primeiro que falta.
  String? _chosen;

  AssistantProposal get _proposal => widget.proposal;

  ProposalField? get _open {
    final wanted =
        _chosen ??
        _proposal.fields
            .where((field) => _proposal.missing.contains(field.name))
            .firstOrNull
            ?.name;
    return _proposal.fields.where((field) => field.name == wanted).firstOrNull;
  }

  void _toggle(String name) =>
      setState(() => _chosen = _open?.name == name ? _none : name);

  void _fill(String name, Object value) {
    setState(() => _chosen = null);
    widget.answers.onFill(_proposal.id, {name: value});
  }

  void _settle(String answer) => widget.answers.onSettle(_proposal.id, answer);

  @override
  Widget build(BuildContext context) {
    final answers = widget.answers;
    final field = _open;
    final canConfirm = _proposal.isComplete && answers.isIdle;
    return CajuiFillForm(
      title: _proposal.title,
      preview: FormPreview.of(_proposal),
      fields: _fields(),
      openField: field?.name,
      onField: answers.isIdle ? _toggle : null,
      editor: field == null
          ? null
          : FieldEditor(
              key: ValueKey('${field.name} ${field.value}'),
              field: field,
              onValue: (value) => _fill(field.name, value),
            ),
      confirmLabel: ProposalAnswers.verbOf(_proposal),
      onConfirm: canConfirm ? () => _settle(ProposalAnswers.yes) : null,
      cancelLabel: widget.isFramed ? 'Agora não' : 'Tirar',
      onCancel: answers.isIdle ? () => _settle(ProposalAnswers.no) : null,
      isBusy: answers.busyId == _proposal.id && _proposal.isComplete,
      isDestructive: _proposal.isRemoval,
      isFramed: widget.isFramed,
    );
  }

  /// Os campos que se corrigem, com o valor escrito pelo servidor, e depois o
  /// que foi calculado, que só se lê.
  List<CajuiFillField> _fields() {
    final written = {
      for (final line in _proposal.lines) line.label: line.value,
    };
    final editable = {for (final field in _proposal.fields) field.label};
    return [
      for (final field in _proposal.fields)
        CajuiFillField(
          id: field.name,
          label: field.label,
          value: written[field.label],
          isMissing: _proposal.missing.contains(field.name),
          isWide: field.kind == ProposalFieldKind.text,
        ),
      for (final line in _proposal.lines)
        if (!editable.contains(line.label))
          CajuiFillField(
            id: line.label,
            label: line.label,
            value: line.value,
            isWide: line.value.length > _narrow,
            canEdit: false,
          ),
    ];
  }
}
