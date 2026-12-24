import 'package:design_system/src/components/button/cajui_button.dart';
import 'package:design_system/src/components/button/cajui_button_size.dart';
import 'package:design_system/src/components/button/cajui_button_variant.dart';
import 'package:design_system/src/components/button/cajui_icon_button.dart';
import 'package:design_system/src/components/notice/toast_time_line.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/theme/cajui_theme_data.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_shadows.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// O aviso de rodapé depois de uma ação: "Conta paga", com "Desfazer".
///
/// Só desenha. Quem mostra, tira da tela e decide quando o tempo acabou é o
/// app; o fio embaixo apenas mostra quanto falta, para o "Desfazer" não sumir
/// de surpresa. Erro não vem aqui: erro usa o `CajuiNotice`, que não some
/// sozinho.
class CajuiToast extends StatelessWidget {
  /// Cria o aviso [message].
  const new({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.duration,
    super.key,
  });

  /// O que aconteceu: "Paguei a energia".
  final String message;

  /// O texto do botão: "Desfazer". Nulo esconde o botão.
  final String? actionLabel;

  /// Chamado ao tocar no botão.
  final VoidCallback? onAction;

  /// Se presente, mostra o botão de fechar.
  final VoidCallback? onDismiss;

  /// O tempo que o fio leva para acabar; nulo usa `CajuiDurations.undo`. Deve
  /// ser o mesmo tempo em que o app tira o aviso.
  final Duration? duration;

  static const _radius = BorderRadius.all(CajuiRadius.lg);

  /// O aviso usa o tema contrário ao da tela, para se soltar do fundo. São os
  /// mesmos pares de cor que o teste de contraste já confere.
  static CajuiThemeData _opposite(CajuiThemeData theme) =>
      theme.colors.brightness == Brightness.light
      ? CajuiThemeData.dark(motionLevel: theme.motionLevel)
      : CajuiThemeData.light(motionLevel: theme.motionLevel);

  @override
  Widget build(BuildContext context) {
    final toast = CajuiTheme(
      data: _opposite(CajuiTheme.of(context)),
      child: Builder(builder: _surface),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: _Rise(key: ValueKey(message), child: toast),
    );
  }

  Widget _surface(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: CajuiTheme.of(context).colors.surface.high,
      borderRadius: _radius,
      boxShadow: CajuiShadows.floating,
    ),
    child: ClipRRect(
      borderRadius: _radius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CajuiSpacing.lg,
              vertical: CajuiSpacing.xs,
            ),
            child: _content(context),
          ),
          ToastTimeLine(duration: duration ?? CajuiDurations.undo),
        ],
      ),
    ),
  );

  /// Com a fonte grande o botão desce: ao lado, caberia uma palavra por linha
  /// para a mensagem.
  Widget _content(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final action = _action();
    final line = Row(
      children: [
        Expanded(child: _text(context)),
        if (!large) ?action,
        if (onDismiss != null)
          CajuiIconButton(
            icon: CajuiIconData.close,
            semanticLabel: 'Fechar aviso',
            onPressed: onDismiss,
          ),
      ],
    );
    if (!large || action == null) return line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [line, action],
    );
  }

  Widget _text(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.md),
      child: Text(
        message,
        style: theme.typography.body.copyWith(color: theme.colors.text.primary),
      ),
    );
  }

  Widget? _action() {
    final label = actionLabel;
    if (label == null) return null;
    return CajuiButton(
      label: label,
      size: CajuiButtonSize.compact,
      variant: CajuiButtonVariant.ghost,
      onPressed: onAction,
      // Desfazer tem som próprio, e o clique por cima o abafaria.
      silent: true,
    );
  }
}

/// A subida do rodapé. Um aviso novo no lugar do antigo sobe de novo, para se
/// perceber que mudou.
class _Rise extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = motionOf(context) == MotionLevel.reduced;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: still ? CajuiDurations.reducedFade : CajuiDurations.base,
      curve: CajuiCurves.enter,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, still ? 0 : (1 - value) * CajuiSpacing.block),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
