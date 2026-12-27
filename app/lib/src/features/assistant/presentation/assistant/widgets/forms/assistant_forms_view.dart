import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_answers.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_form.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Os cadastros que a Juju entendeu, à espera do sim: um cartão para um só,
/// e a lista com "Guardar tudo" para vários (RN-1202 e RN-1204).
class AssistantFormsView extends StatefulWidget {
  /// Cria as fichas de [proposals]; [batchId] é o conjunto inteiro.
  const new({
    required this.proposals,
    required this.batchId,
    required this.answers,
    super.key,
  });

  /// As fichas, na ordem do pedido. Nunca vazia.
  final List<AssistantProposal> proposals;

  /// O identificador do conjunto; nulo num servidor de antes.
  final String? batchId;

  /// O que fazer com cada toque.
  final ProposalAnswers answers;

  @override
  State<AssistantFormsView> createState() => _AssistantFormsViewState();
}

class _AssistantFormsViewState extends State<AssistantFormsView> {
  static const _none = '';

  /// A ficha que a pessoa abriu; nula enquanto ela não escolheu, e aí abre a
  /// primeira a que falta um dado.
  String? _chosen;

  String? get _open =>
      _chosen ??
      widget.proposals.where((each) => !each.isComplete).firstOrNull?.id;

  void _toggle(String id) => setState(() => _chosen = _open == id ? _none : id);

  /// Depois de preencher, a lista volta a abrir sozinha a próxima ficha
  /// incompleta.
  void _fill(String id, Map<String, Object> values) {
    setState(() => _chosen = null);
    widget.answers.onFill(id, values);
  }

  @override
  Widget build(BuildContext context) {
    final proposals = widget.proposals;
    if (proposals.length > 1) return _batch(proposals);
    return ProposalForm(proposals.single, answers: widget.answers);
  }

  Widget _batch(List<AssistantProposal> proposals) {
    final answers = widget.answers;
    final verbs = {for (final each in proposals) ProposalAnswers.verbOf(each)};
    final verb = verbs.length == 1 ? verbs.single : 'Confirmar';
    final id = widget.batchId ?? proposals.first.id;
    final isReady = proposals.every((each) => each.isComplete);
    void settle(String answer) => answers.onSettle(id, answer);
    return CajuiBatchCard(
      title: '${proposals.length} para ${verb.toLowerCase()}',
      confirmLabel: '$verb tudo',
      onConfirm: isReady && answers.isIdle
          ? () => settle(ProposalAnswers.yes)
          : null,
      cancelLabel: 'Nenhum',
      onCancel: answers.isIdle ? () => settle(ProposalAnswers.no) : null,
      isBusy: answers.busyId == id,
      isDestructive: proposals.every((each) => each.isRemoval),
      children: [
        for (final (index, each) in proposals.indexed)
          CajuiEntrance(
            key: ValueKey(each.id),
            index: index,
            child: _row(each),
          ),
      ],
    );
  }

  Widget _row(AssistantProposal proposal) => CajuiBatchRow(
    title: proposal.subject,
    subtitle: _summary(proposal),
    isReady: proposal.isComplete,
    isOpen: _open == proposal.id,
    onPressed: () => _toggle(proposal.id),
    child: ProposalForm(
      proposal,
      isFramed: false,
      answers: ProposalAnswers(
        onFill: _fill,
        onSettle: widget.answers.onSettle,
        busyId: widget.answers.busyId,
      ),
    ),
  );

  /// Fechada, a ficha diz o que falta ou o que será guardado.
  static String _summary(AssistantProposal proposal) {
    final missing = [
      for (final field in proposal.fields)
        if (proposal.missing.contains(field.name)) field.label.toLowerCase(),
    ];
    if (missing.isNotEmpty) return 'Falta: ${missing.join(', ')}';
    return [
      for (final line in proposal.lines.skip(1).take(2))
        '${line.label} ${line.value}',
    ].join(' · ');
  }
}
