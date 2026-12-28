import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/speech_input.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_chip.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O campo de pergunta, com o microfone dentro e o botão de enviar ao lado.
///
/// Tocar no campo mostra embaixo o modelo que responde (RN-1209): fora da
/// hora de escrever, ele só ocuparia a tela.
///
/// Enquanto a resposta chega, dá para ir escrevendo a próxima pergunta, e o
/// microfone dá lugar ao botão de parar. Continua uma pergunta por vez: o
/// que for escrito fica no campo até a resposta acabar.
class AssistantComposer extends ConsumerStatefulWidget {
  /// Cria o campo. [onSend] recebe a pergunta digitada; [onSpoken], a
  /// falada pelo microfone. Com [onStop], há uma resposta chegando, e é ele
  /// que a interrompe.
  const new({
    required this.onSend,
    this.onSpoken,
    this.onStop,
    this.onFocused,
    this.onTalk,
    super.key,
  });

  /// Chamado com a pergunta digitada.
  final ValueChanged<String> onSend;

  /// Chamado com a pergunta falada: a resposta volta falada (BL-135). Sem
  /// ele, a falada vai por [onSend].
  final ValueChanged<String>? onSpoken;

  /// Para a resposta que está chegando; nulo quando não há nenhuma, e então
  /// dá para perguntar.
  final VoidCallback? onStop;

  /// Chamado quando o campo ganha o foco — e, com ele, o teclado sobe e a
  /// conversa encolhe. Quem está escrevendo quer ver o fim dela.
  final VoidCallback? onFocused;

  /// Abre a conversa por voz. O botão só aparece com a voz da Juju no
  /// aparelho e um reconhecedor para ouvir (06/12/2026).
  final VoidCallback? onTalk;

  /// O teto da pergunta, o mesmo do servidor (RN-952).
  static const maxLength = 1000;

  @override
  ConsumerState<AssistantComposer> createState() => _AssistantComposerState();
}

class _AssistantComposerState extends ConsumerState<AssistantComposer> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _canDictate = false;
  bool _canTalk = false;
  bool _listening = false;

  /// O campo está com o foco, e o teclado, aberto.
  bool _isWriting = false;

  /// O último ditado voltou sem texto: a tela diz, em vez de ficar parada.
  bool _heardNothing = false;

  bool get _canAsk => widget.onStop == null;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    unawaited(_askIfCanDictate());
  }

  Future<void> _askIfCanDictate() async {
    final can = await ref.read(speechInputProvider).isAvailable();
    final talk = await ref.read(voiceListenerProvider).isAvailable();
    if (mounted) {
      setState(() {
        _canDictate = can;
        _canTalk = talk;
      });
    }
  }

  /// Ouve e **manda**: "segurar o microfone, dizer e pronto", como o dono
  /// pediu em 11/10/2026 (BL-050). Até ali o texto parava no campo, à espera
  /// de um toque (ADR-018); a Juju passou a lançar sozinha e a mostrar o que
  /// fez com o Desfazer ao lado (ADR-021), e a conferência mudou de lugar —
  /// da frase ouvida para o lançamento feito.
  Future<void> _dictate() async {
    if (_listening || !_canAsk) return;
    CajuiFeedbackScope.of(context).voiceTurn();
    setState(() {
      _listening = true;
      _heardNothing = false;
    });
    final heard = (await ref.read(speechInputProvider).listen())?.trim();
    if (!mounted) return;
    setState(() => _listening = false);
    // Desistiu, não falou ou o reconhecedor não entendeu: nada sai. Mandar
    // aqui levaria o rascunho que estava no campo, e a Juju o lançaria
    // sozinha sem a pessoa ter confirmado nada.
    if (heard == null || heard.isEmpty) {
      setState(() => _heardNothing = true);
      return;
    }
    _text.text = heard;
    _send(spoken: true);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _onFocus() {
    setState(() => _isWriting = _focus.hasFocus);
    if (_isWriting) widget.onFocused?.call();
  }

  void _send({bool spoken = false}) {
    final question = _text.text.trim();
    if (question.isEmpty || !_canAsk) return;
    final send = spoken ? widget.onSpoken ?? widget.onSend : widget.onSend;
    send(
      question.length > AssistantComposer.maxLength
          ? question.substring(0, AssistantComposer.maxLength)
          : question,
    );
    _text.clear();
    setState(() => _heardNothing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_listening) _listeningLine(context),
        if (_heardNothing) _nothingLine(context),
        _row(),
        CajuiUnfold(child: _isWriting ? _model() : null),
      ],
    );
  }

  Widget _model() => const Align(
    alignment: Alignment.centerLeft,
    child: JujuModeChip(JujuChannel.chat),
  );

  /// "Ouvindo", com os pontos que respiram: a pessoa sabe que pode falar.
  Widget _listeningLine(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: Row(
        children: [
          CajuiLoadingDots(
            color: theme.colors.action.primary,
            semanticLabel: 'Ouvindo',
          ),
          const SizedBox(width: CajuiSpacing.sm),
          Text('Ouvindo', style: theme.typography.label),
        ],
      ),
    );
  }

  /// Falou e nada saiu, ou desistiu: nos dois casos nada foi enviado.
  Widget _nothingLine(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
    child: Semantics(
      liveRegion: true,
      child: Text(
        ErrorTexts.of(ErrorCode.voice04).message,
        style: CajuiTheme.of(context).typography.label,
      ),
    ),
  );

  /// O campo e, ao lado, o que cabe fazer agora: com algo escrito, enviar;
  /// com o campo vazio, conversar por voz.
  Widget _row() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _field()),
        const SizedBox(width: CajuiSpacing.sm),
        if (_showTalk && !_hasText) _talkButton() else _sendButton(),
      ],
    );
  }

  /// O microfone; com uma resposta chegando, o botão que a interrompe.
  Widget? get _trailing {
    if (widget.onStop case final stop?) {
      return CajuiIconButton(
        icon: CajuiIconData.stop,
        semanticLabel: 'Parar a resposta',
        onPressed: stop,
      );
    }
    if (!_canDictate) return null;
    return CajuiIconButton(
      icon: CajuiIconData.microphone,
      semanticLabel: _listening ? 'Ouvindo' : 'Ditar a pergunta',
      onPressed: _listening ? null : _dictate,
    );
  }

  bool get _hasText => _text.text.trim().isNotEmpty;

  Widget _sendButton() => CajuiIconButton(
    icon: CajuiIconData.arrowUp,
    semanticLabel: 'Enviar',
    variant: CajuiButtonVariant.primary,
    onPressed: _canAsk && _hasText ? _send : null,
  );

  Widget _talkButton() => CajuiIconButton(
    icon: CajuiIconData.voiceWave,
    semanticLabel: 'Conversar por voz',
    onPressed: _canAsk ? widget.onTalk : null,
  );

  bool get _showTalk =>
      widget.onTalk != null && _canTalk && ref.watch(jujuTalkProvider).ready;

  Widget _field() => CajuiTextField(
    label: 'Sua pergunta',
    hint: 'Quanto eu tenho agora?',
    controller: _text,
    focusNode: _focus,
    onChanged: (_) => setState(() => _heardNothing = false),
    // A tecla do teclado manda também, sem procurar o botão.
    textInputAction: TextInputAction.send,
    onSubmitted: (_) => _send(),
    trailing: _trailing,
  );
}
