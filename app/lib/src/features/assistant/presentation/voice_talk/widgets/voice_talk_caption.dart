import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A legenda embaixo do orbe: o estado com os pontos que respiram, o que
/// foi ouvido em letra grande, a resposta menor e a dica do que fazer.
///
/// Quem não ouve, ou está num lugar barulhento, acompanha a conversa
/// inteira por aqui.
class VoiceTalkCaption extends StatelessWidget {
  /// Cria a legenda de [state].
  const new({required this.state, super.key});

  /// O estado da conversa.
  final VoiceTalkState state;

  /// A resposta é longa às vezes: o resto está na conversa escrita.
  static const answerLines = 4;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final type = theme.typography;
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _status(type),
          const SizedBox(height: CajuiSpacing.md),
          _fade(
            _spokenKey,
            _line(state.spoken, 3, type.title, theme.colors.text.primary),
          ),
          const SizedBox(height: CajuiSpacing.sm),
          _fade(
            state.answer,
            _line(
              state.answer,
              answerLines,
              type.body,
              theme.colors.text.muted,
            ),
          ),
          const SizedBox(height: CajuiSpacing.sm),
          _fade(
            state.hint,
            Text(
              state.hint,
              style: type.caption.copyWith(color: theme.colors.text.muted),
            ),
          ),
        ],
      ),
    );
  }

  /// Enquanto a pessoa fala, o texto cresce palavra a palavra no mesmo
  /// lugar; fora disso, cada frase nova entra num esmaecer.
  Object get _spokenKey =>
      state is VoiceTalkListening ? VoiceTalkListening : state.spoken;

  /// O texto novo entra esmaecendo sobre o antigo, sem troca seca (o dono
  /// achou a primeira versão brusca, 06/12/2026).
  static Widget _fade(Object key, Widget child) => AnimatedSwitcher(
    duration: CajuiDurations.slow,
    switchInCurve: CajuiCurves.enter,
    child: KeyedSubtree(key: ValueKey(key), child: child),
  );

  static Widget _line(String text, int lines, TextStyle style, Color color) =>
      Text(
        text,
        textAlign: TextAlign.center,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: style.copyWith(color: color),
      );

  Widget _status(CajuiTypography type) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (state is! VoiceTalkPaused)
        const CajuiLoadingDots(color: CajuiDuskPalette.gold, semanticLabel: ''),
      const SizedBox(width: CajuiSpacing.sm),
      _fade(
        state.label,
        Text(
          state.label,
          style: type.label.copyWith(color: CajuiDuskPalette.gold),
        ),
      ),
    ],
  );
}
