import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_notice.dart';
import 'package:cajui/src/core/errors/error_text.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/answer_link.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/confirmation_ask.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_listen_button.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_quick_replies.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_undo_list.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/assistant_forms_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_answers.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/answer_pieces_view.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O que voltou de uma pergunta, na conversa: a resposta, com o que o
/// assistente fez e o botão de desfazer, a que foi interrompida, ou o erro
/// do catálogo.
class AssistantReplyView extends StatefulWidget {
  /// Mostra [reply]. [onRetry] pergunta de novo; [onUndo] desfaz uma ação.
  /// Com [arriving], a resposta ainda está chegando: só a fala, sem botões.
  /// Com [onCapture], a falha oferece lançar a frase pela conferência.
  const new({
    required this.reply,
    required this.onUndo,
    this.onRetry,
    this.arriving = false,
    this.canUndo = true,
    this.onCapture,
    this.onLink,
    this.onQuickReply,
    this.answers,
    this.onListen,
    this.speaking = false,
    super.key,
  });

  /// O alto-falante da resposta: fala ou cala (BL-135). Sem ele — a voz não
  /// está no aparelho —, o botão não aparece.
  final VoidCallback? onListen;

  /// Se esta resposta está sendo falada agora.
  final bool speaking;

  /// Se este aparelho pode desfazer: só o celular grava. Na consulta pela
  /// web o botão não aparece — lá, gravar estoura por construção (T-12).
  final bool canUndo;

  /// O que voltou.
  final AssistantReply reply;

  /// Se mais frases desta resposta ainda vêm.
  final bool arriving;

  /// Chamado por "Perguntar de novo" e "Tentar de novo". Só a última
  /// resposta recebe: repetir a partir de uma falha antiga refaria outra
  /// pergunta.
  final VoidCallback? onRetry;

  /// Chamado por "Desfazer", com a ação a desfazer.
  /// Devolve `false` quando nada foi desfeito.
  final Future<bool> Function(AssistantActionDone action) onUndo;

  /// O caminho sem a Juju para um gasto dito (RN-1091): sem rede ou com a
  /// IA fora do ar, a frase abre a conferência, que funciona no aparelho.
  /// `null` quando a frase não conta um gasto.
  final VoidCallback? onCapture;

  /// Abre o lugar para onde a resposta aponta (`AnswerLink`); sem ele, a
  /// resposta não ganha atalho.
  final ValueChanged<AnswerLink>? onLink;

  /// Responde à pergunta da Juju com um toque ("Pode", "Não"); só a
  /// última resposta recebe, para pergunta velha não ganhar botão.
  final ValueChanged<String>? onQuickReply;

  /// O que fazer com os toques nas fichas; nulo quando a conversa já seguiu,
  /// e aí elas saem: a resposta de baixo diz o que aconteceu.
  final ProposalAnswers? answers;

  /// A frase do assistente para [code]. O catálogo traz, em alguns códigos,
  /// uma frase por tela; aqui vale a do assistente, e só a saída que faz
  /// sentido numa conversa.
  ///
  /// Qualquer código pode chegar aqui — o servidor devolve o que ele quiser
  /// —, e chave sem valor derruba a tela que deveria contar o erro. Quando
  /// falta valor para montar a frase exata, sai a genérica: **dizer menos é
  /// melhor do que cair**. Um teste percorre o catálogo inteiro.
  static ErrorText textOf(ErrorCode code, {int? retryAfterSeconds}) {
    final values = {
      'recurso': 'O assistente',
      'segundos': '${retryAfterSeconds ?? 60}',
      // Conversar não tem fila de envio: a frase do `E-APP-01` termina em
      // "continua salvo" e ponto.
      'fila': '',
      'ação': 'responder',
      'mês': CalendarWords.month(
        LocalDate.fromDateTime(DateTime.now()).budgetMonth,
      ),
    };
    final catalog = ErrorTexts.of(code).inContext('No assistente');
    final missing = catalog.placeholders.difference(values.keys.toSet());
    final text = missing.isEmpty
        ? catalog.fill(values)
        : ErrorTexts.of(ErrorCode.srv01).fill(values);
    final retry = text.actions.where((a) => a.contains('de novo')).take(1);
    return ErrorText(text.message, actions: retry.toList());
  }

  @override
  State<AssistantReplyView> createState() => _AssistantReplyViewState();
}

class _AssistantReplyViewState extends State<AssistantReplyView> {
  /// Se a saída da falha já foi usada — "Tentar de novo" ou "Lançar pela
  /// conferência". Usada, as duas somem desta resposta: um segundo toque
  /// lançaria o mesmo gasto outra vez.
  bool _used = false;

  void _once(VoidCallback action) {
    if (_used) return;
    setState(() => _used = true);
    action();
  }

  @override
  Widget build(BuildContext context) => switch (widget.reply) {
    final AssistantAnswered answered => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A resposta nova chega palavra por palavra (escolha 7 do dono).
        CajuiChatBubble(
          answered.text,
          streamed: true,
          arriving: widget.arriving,
        ),
        if (!widget.arriving) ..._extras(answered),
      ],
    ),
    AssistantStopped(:final partial, :final actions) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (partial.isNotEmpty) CajuiChatBubble(partial, streamed: true),
        _stoppedLine(context),
        ..._undoRows(actions),
      ],
    ),
    AssistantFailed(:final code, :final retryAfterSeconds) => _failed(
      code,
      retryAfterSeconds,
    ),
  };

  /// O que acompanha a resposta inteira: a voz, o que foi feito, os cartões
  /// e as fichas, ou o atalho e as respostas rápidas.
  List<Widget> _extras(AssistantAnswered reply) {
    final actions = reply.actions;
    final isPlain =
        actions.isEmpty && reply.proposals.isEmpty && reply.pieces.isEmpty;
    return [
      if (widget.onListen case final listen?)
        AssistantListenButton(onPressed: listen, isSpeaking: widget.speaking),
      ..._undoRows(actions),
      if (reply.pieces.isNotEmpty) AnswerPiecesView(reply: reply),
      CajuiUnfold(child: _forms(reply)),
      if (isPlain) ...[?_link(reply.text), ?_quickReplies(reply.text)],
      ?_registryUndo(actions),
    ];
  }

  /// As fichas à espera do sim, e o aviso do toque que não chegou.
  Widget? _forms(AssistantAnswered reply) {
    final answers = widget.answers;
    if (answers == null || reply.proposals.isEmpty) return null;
    return Column(
      key: const ValueKey('forms'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.sm,
      children: [
        AssistantFormsView(
          proposals: reply.proposals,
          batchId: reply.batchId,
          answers: answers,
        ),
        if (reply.problem case final code?)
          CajuiNotice(what: AssistantReplyView.textOf(code).message),
      ],
    );
  }

  List<Widget> _undoRows(List<AssistantActionDone> actions) {
    final undoable = actions.where((action) => action.isUndoable).toList();
    return [
      if (widget.canUndo && undoable.isNotEmpty)
        AssistantUndoList(actions: undoable, onUndo: widget.onUndo),
    ];
  }

  /// A pessoa parou: a fala fica como estava, e a linha diz por que acaba
  /// ali.
  Widget _stoppedLine(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Text(
        'Resposta interrompida',
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    );
  }

  Widget _failed(ErrorCode code, int? retryAfterSeconds) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorNotice(
          error: (code: code, text: _failure(code, retryAfterSeconds)),
          onAction: (_) => _once(() => widget.onRetry?.call()),
        ),
        if (!_used) ?_capture(),
      ],
    ),
  );

  /// O texto da falha; depois de usada a saída, ou numa falha antiga, sem
  /// botão.
  ErrorText _failure(ErrorCode code, int? retryAfterSeconds) {
    final text = AssistantReplyView.textOf(
      code,
      retryAfterSeconds: retryAfterSeconds,
    );
    final offers = !_used && widget.onRetry != null;
    return offers ? text : ErrorText(text.message);
  }

  /// "Sim" e "Não" debaixo do pedido de confirmação da Juju: ela propõe, e
  /// a pessoa confirma com um toque, sem digitar (16/10/2026). Pergunta que
  /// um sim não responde fica sem botão ([ConfirmationAsk]).
  Widget? _quickReplies(String text) {
    final reply = widget.onQuickReply;
    if (reply == null || !ConfirmationAsk.isIn(text)) return null;
    return AssistantQuickReplies(const [
      (label: 'Sim', says: 'Sim'),
      (label: 'Não', says: 'Não'),
    ], onAnswer: reply);
  }

  /// O cadastro corrigido volta à versão de antes, e quem guarda as versões
  /// é o servidor: o botão pede a ela, em vez de o app adivinhar.
  Widget? _registryUndo(List<AssistantActionDone> actions) {
    final reply = widget.onQuickReply;
    final changed = actions.where((action) => action.isUndoneByAsking);
    if (reply == null || changed.isEmpty) return null;
    return AssistantQuickReplies([
      (
        label: 'Desfazer',
        says: 'Desfaça a última mudança em ${changed.last.label}',
      ),
    ], onAnswer: reply);
  }

  /// O atalho para conferir o número na tela dele.
  Widget? _link(String text) {
    final link = AnswerLink.of(text);
    final open = widget.onLink;
    if (link == null || open == null) return null;
    return Align(
      alignment: Alignment.centerLeft,
      child: CajuiButton(
        label: switch (link) {
          AnswerLink.month => 'Ver no Meu mês',
          AnswerLink.debts => 'Ver as dívidas',
        },
        variant: CajuiButtonVariant.ghost,
        onPressed: () => open(link),
      ),
    );
  }

  /// "Lançar pela conferência", quando a frase é um gasto dito.
  Widget? _capture() {
    final capture = widget.onCapture;
    if (capture == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.sm),
      child: CajuiButton(
        label: 'Lançar pela conferência',
        icon: CajuiIconData.receipt,
        variant: CajuiButtonVariant.secondary,
        onPressed: () => _once(capture),
      ),
    );
  }
}
