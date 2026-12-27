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
  const new({required this.state, this.isCompact = false, super.key});

  /// O estado da conversa.
  final VoiceTalkState state;

  /// Com cartões na tela, a legenda encolhe: o que importa está neles.
  final bool isCompact;

  /// A resposta é longa às vezes: o resto está na conversa escrita.
  static const answerLines = 4;
  static const _compactLines = 2;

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
          if (!isCompact || state is VoiceTalkListening) ...[
            const SizedBox(height: CajuiSpacing.md),
            _fade(
              _spokenKey,
              _line(
                state.spoken,
                isCompact ? _compactLines : 3,
                isCompact ? type.bodyStrong : type.title,
                theme.colors.text.primary,
              ),
            ),
          ],
          const SizedBox(height: CajuiSpacing.sm),
          _fade(state.answer, _answer(theme)),
          const SizedBox(height: CajuiSpacing.sm),
          _fade(state.hint, _hint(theme)),
        ],
      ),
    );
  }

  Widget _answer(CajuiThemeData theme) => _line(
    state.answer,
    isCompact ? _compactLines : answerLines,
    theme.typography.body,
    theme.colors.text.muted,
  );

  Widget _hint(CajuiThemeData theme) => Text(
    state.hint,
    style: theme.typography.caption.copyWith(color: theme.colors.text.muted),
  );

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
