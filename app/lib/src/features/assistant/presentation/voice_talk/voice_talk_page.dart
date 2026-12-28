import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/assistant_forms_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_answers.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/pieces/answer_pieces_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_words.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/widgets/voice_ear_offer.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/widgets/voice_talk_caption.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/widgets/voice_talk_stage.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa por voz com a Juju, em tela cheia (06/12/2026).
///
/// O orbe no meio mostra de quem é a vez: ouvindo, pulsa com a voz;
/// pensando, os fios de capim dourado giram; falando, ondas saem da borda.
/// Ninguém precisa tocar na tela: quando ela termina, o microfone abre de
/// novo. Um toque no orbe interrompe a fala ou a espera, e duas escutas sem ninguém
/// falar encerram a conversa. Tudo o que foi dito fica na conversa
/// escrita, com o "Desfazer" do que ela lançou.
class VoiceTalkPage extends ConsumerStatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  ConsumerState<VoiceTalkPage> createState() => _VoiceTalkPageState();
}

class _VoiceTalkPageState extends ConsumerState<VoiceTalkPage> {
  /// O app saiu da frente: a conversa pausa, e a voz não fala sozinha no
  /// bolso.
  late final AppLifecycleListener _lifecycle;

  VoiceTalkViewModel get _talk => ref.read(voiceTalkProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_talk.pause()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_talk.start());
    });
  }

  /// Outra tela por cima, como a fatura que ela indicou: a conversa pausa, e
  /// o microfone não fica ouvindo atrás dela.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_talk.pause());
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Dois pops do card por vez, o mesmo som do saldo: quando o microfone
  /// abre e quando ele entendeu a pergunta (BL-140, 07/12/2026). O segundo
  /// diz que a pergunta chegou: sem ele, o silêncio enquanto a Juju pensa
  /// parecia travamento. Quando ela começa a falar não há pop, porque a
  /// voz já diz isso sozinha.
  void _onChange(VoiceTalkState? before, VoiceTalkState now) {
    final opened = now is VoiceTalkListening && before is! VoiceTalkListening;
    final heard = now is VoiceTalkThinking && before is VoiceTalkListening;
    if (opened || heard) CajuiFeedbackScope.of(context).voiceTurn();
    if (now is VoiceTalkEnded) {
      context.coordinator(assistantCoordinatorProvider).close();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(voiceTalkProvider, _onChange);
    final state = ref.watch(voiceTalkProvider);
    final motion = CajuiTheme.of(context).motionLevel;
    return CajuiTheme(
      data: CajuiThemeData.dark(motionLevel: motion),
      child: CajuiSystemBars(
        child: ColoredBox(
          color: CajuiDuskPalette.night,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(CajuiSpacing.lg),
              child: _talking(state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _talking(VoiceTalkState state) {
    final cards = _cards();
    return Column(
      children: [
        _header(),
        Expanded(
          child: VoiceTalkStage(orb: _orb(state), cards: cards),
        ),
        if (state is VoiceTalkDenied)
          _denied()
        else
          VoiceTalkCaption(state: state, isCompact: cards != null),
        if (state is VoiceTalkPaused && state.problem != null)
          const VoiceEarOffer(),
        const SizedBox(height: CajuiSpacing.xl),
        _controls(state),
      ],
    );
  }

  /// No alto, o modo em uso, quando não é o Padrão: na voz ele se ouve na
  /// espera, e a pessoa sabe por quê.
  String _title() {
    const title = 'Conversa com a ${AssistantIdentity.name}';
    final mode = ref.watch(jujuModeProvider);
    return mode == JujuMode.standard ? title : '$title · ${mode.label}';
  }

  Widget _header() => Builder(
    builder: (context) {
      final theme = CajuiTheme.of(context);
      return Row(
        children: [
          Expanded(
            child: Text(
              _title(),
              style: theme.typography.label.copyWith(
                color: theme.colors.text.muted,
              ),
            ),
          ),
          CajuiIconButton(
            icon: CajuiIconData.close,
            semanticLabel: 'Sair da conversa por voz',
            onPressed: () => unawaited(_talk.end()),
          ),
        ],
      );
    },
  );

  Widget _orb(VoiceTalkState state) => CajuiVoiceOrb(
    mood: state.mood,
    level: state.level,
    style: ref.watch(voiceOrbStyleProvider),
    semanticLabel: '${AssistantIdentity.name}: ${state.label}',
    onTap: () => unawaited(_talk.interrupt()),
  );

  /// Os cartões da última resposta: ouvir seis valores e confirmar sem vê-los
  /// é pedir erro. Nulo enquanto a próxima resposta não vem.
  Widget? _cards() {
    final written = ref.watch(assistantProvider);
    final reply = written is AssistantTalking && !written.isWaiting
        ? written.lastReply
        : null;
    if (reply is! AssistantAnswered) return null;
    if (reply.proposals.isEmpty && reply.pieces.isEmpty) return null;
    return Column(
      key: ValueKey((written as AssistantTalking).exchanges.length),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.md,
      children: [
        if (reply.pieces.isNotEmpty) AnswerPiecesView(reply: reply),
        if (reply.proposals.isNotEmpty)
          AssistantFormsView(
            proposals: reply.proposals,
            batchId: reply.batchId,
            answers: _answers(reply.busyId),
          ),
        if (reply.problem case final code?)
          CajuiNotice(what: AssistantReplyView.textOf(code).message),
      ],
    );
  }

  ProposalAnswers _answers(String? busyId) => ProposalAnswers(
    busyId: busyId,
    onFill: (id, values) => unawaited(
      _talk.touch((chat, index) => chat.fill(index, id, values, byVoice: true)),
    ),
    onSettle: (id, answer) => unawaited(
      _talk.touch(
        (chat, index) => chat.settle(index, id, answer, byVoice: true),
      ),
    ),
  );

  Widget _denied() => Builder(
    builder: (context) {
      final theme = CajuiTheme.of(context);
      return Text(
        ErrorTexts.of(ErrorCode.voice01).message,
        textAlign: TextAlign.center,
        style: theme.typography.body.copyWith(color: theme.colors.text.primary),
      );
    },
  );

  Widget _controls(VoiceTalkState state) {
    final (label, action) = switch (state) {
      VoiceTalkDenied() => ('Permitir o microfone', _talk.start),
      VoiceTalkPaused() => ('Continuar', () async => _talk.resume()),
      _ => ('Pausar', _talk.pause),
    };
    return Row(
      children: [
        Expanded(
          child: CajuiButton(
            label: label,
            variant: CajuiButtonVariant.ghost,
            onPressed: state is VoiceTalkStarting
                ? null
                : () => unawaited(action()),
          ),
        ),
        const SizedBox(width: CajuiSpacing.md),
        Expanded(
          child: CajuiButton(
            label: 'Sair',
            onPressed: () => unawaited(_talk.end()),
          ),
        ),
      ],
    );
  }
}
