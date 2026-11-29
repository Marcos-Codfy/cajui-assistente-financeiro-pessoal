import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/chat_bubble.dart';
import 'package:gallery/src/pages/screens/assistant/juju_composer.dart';
import 'package:gallery/src/pages/screens/assistant/juju_screen.dart';
import 'package:gallery/src/pages/screens/assistant/statement_sample.dart';
import 'package:gallery/src/pages/screens/assistant/statement_script.dart';
import 'package:gallery/src/pages/screens/assistant/statement_step.dart';

/// O extrato conferido com a Juju, de verdade: os botões respondem, a
/// conversa anda e o "Pode lançar" conta o que entra (RN-1111 a RN-1119).
///
/// É interativa de propósito. Numa tela parada, cada fala já respondida
/// apareceria com os botões ainda à vista, o que no app nunca acontece: a
/// fala respondida vira fala comum, e a resposta vira uma fala de quem usa.
class StatementTalk extends StatefulWidget {
  /// Cria a conversa. Com [launched], ela abre no fim, lançada; com
  /// [saving], abre gravando o lote.
  const new({this.launched = false, this.saving = false, super.key});

  /// Se a conversa abre no fim, depois do "Pode lançar".
  final bool launched;

  /// Se a conversa abre no "Lançando…".
  final bool saving;

  @override
  State<StatementTalk> createState() => _StatementTalkState();
}

class _StatementTalkState extends State<StatementTalk> {
  late StatementScript _script = _start();

  final _scroll = ScrollController();

  StatementScript _start() {
    if (!widget.launched && !widget.saving) return StatementScript();
    final script = StatementScript.answered();
    if (widget.launched) script.launch();
    return script;
  }

  @override
  void initState() {
    super.initState();
    // A conversa que abre no fim já nasce lá, sem deslizar até ele.
    if (widget.launched || widget.saving) _followLatest(glide: false);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Cada resposta muda a conversa e a leva até a fala mais nova, como no
  /// app: a pergunta seguinte nasce embaixo, fora da tela.
  void _update(VoidCallback change) {
    setState(change);
    _followLatest();
  }

  void _followLatest({bool glide = true}) => WidgetsBinding.instance
      .addPostFrameCallback((_) => unawaited(_toEnd(glide: glide)));

  Future<void> _toEnd({required bool glide}) async {
    if (!mounted || !_scroll.hasClients) return;
    // No movimento reduzido, a conversa salta para o fim, sem deslizar.
    final reduced = CajuiTheme.of(context).motionLevel == MotionLevel.reduced;
    if (glide && !reduced) {
      await _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: CajuiDurations.base,
        curve: CajuiCurves.enter,
      );
    }
    // A lista monta só o que está perto da tela: ao chegar no fim que ela
    // conhecia, monta mais um pedaço. Dois saltos alcançam o fim de verdade.
    for (var jump = 0; jump < 2; jump++) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// No app, "Pronto", "Conferir depois" e "Descartar" fecham a conversa.
  /// Aqui ela recomeça, para poder ser vista de novo.
  void _restart() => _update(() => _script = StatementScript());

  /// Gravando ou lançado, o campo de pergunta volta: o rodapé do extrato só
  /// existe com a conversa aberta.
  bool get _open => !_script.launched && !widget.saving;

  @override
  Widget build(BuildContext context) {
    return JujuScreen(
      controller: _scroll,
      footer: _open ? _footer() : const JujuComposer(),
      children: [
        for (final turn in _script.history) ...[
          ChatBubble(turn.juju, speaker: JujuScreen.speaker),
          if (turn.answer case final answer?)
            ChatBubble(answer, fromUser: true),
        ],
        if (widget.saving)
          const ChatBubble(StatementSample.saving, speaker: JujuScreen.speaker)
        else
          _current(),
      ],
    );
  }

  /// A fala que pede resposta agora.
  Widget _current() {
    final options = _script.options;
    return CajuiChatPrompt(
      _script.said,
      speaker: JujuScreen.speaker,
      rows: _rows(),
      actions: _actions(),
      options: options,
      onOption: options.isEmpty
          ? null
          : (answer) => _update(() => _script.pick(answer)),
    );
  }

  /// A lista curta da fala de agora, quando aberta.
  List<CajuiPromptRow> _rows() {
    final step = _script.step;
    if (!_script.expanded.contains(step)) return const [];
    return switch (step) {
      StatementStep.installments => StatementSample.installmentRows,
      StatementStep.block => StatementSample.marketRows,
      StatementStep.already => StatementSample.alreadyRows,
      _ => const [],
    };
  }

  List<CajuiPromptAction> _actions() => switch (_script.step) {
    StatementStep.installments => _three(
      ('Lançar', () => _script.installments(launch: true)),
      ('Não lançar', () => _script.installments(launch: false)),
    ),
    StatementStep.block => _three(
      ('Confere', _script.confirmBlock),
      ('Corrigir', _script.correct),
    ),
    StatementStep.already => _three(
      ('Confere', () => _script.already(include: false)),
      ('Incluir todas', () => _script.already(include: true)),
    ),
    StatementStep.done => [
      (label: 'Pronto', onPressed: _restart, primary: true),
      (
        label: 'Desfazer tudo',
        onPressed: () => _update(_script.undo),
        primary: false,
      ),
    ],
    _ => const [],
  };

  /// A resposta principal, "Ver as linhas" no meio — que vira "Esconder as
  /// linhas" com a lista aberta — e a outra resposta.
  List<CajuiPromptAction> _three(
    (String, VoidCallback) main,
    (String, VoidCallback) other,
  ) {
    final step = _script.step;
    final open = _script.expanded.contains(step);
    return [
      (label: main.$1, onPressed: () => _update(main.$2), primary: true),
      (
        label: open ? 'Esconder as linhas' : 'Ver as linhas',
        onPressed: () => _update(
          () =>
              open ? _script.expanded.remove(step) : _script.expanded.add(step),
        ),
        primary: false,
      ),
      (label: other.$1, onPressed: () => _update(other.$2), primary: false),
    ];
  }

  /// O pé da conversa, como o do app: "Pode lançar" sempre à mão, e
  /// "Conferir depois" e "Descartar" lado a lado (RN-1115).
  Widget _footer() {
    final count = _script.count;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiButton(
          label: StatementSample.launch(count),
          icon: CajuiIconData.check,
          expand: true,
          onPressed: count == 0 ? null : () => _update(_script.launch),
        ),
        const SizedBox(height: CajuiSpacing.sm),
        Row(
          children: [
            for (final label in const ['Conferir depois', 'Descartar'])
              Expanded(
                child: CajuiButton(
                  label: label,
                  variant: CajuiButtonVariant.ghost,
                  expand: true,
                  onPressed: _restart,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
