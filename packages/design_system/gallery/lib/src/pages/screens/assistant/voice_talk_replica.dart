import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A conversa por voz com a Juju, como no app (06/12/2026): o orbe no meio,
/// a legenda embaixo e os botões de pausar e sair. Tela cheia, no escuro da
/// noite do cerrado, sem as abas.
class VoiceTalkReplica extends StatelessWidget {
  /// Cria a tela no estado [status], com o orbe em [mood].
  const new({
    required this.mood,
    required this.status,
    required this.hint,
    this.spoken = '',
    this.answer = '',
    this.style = CajuiVoiceOrbStyle.standard,
    this.offer,
    this.card,
    super.key,
  });

  /// O jeito do orbe.
  final CajuiVoiceMood mood;

  /// O estado em uma palavra: Ouvindo, Pensando, Falando.
  final String status;

  /// A dica do que fazer.
  final String hint;

  /// O que foi ouvido, em letra grande.
  final String spoken;

  /// A frase que ela está dizendo, menor.
  final String answer;

  /// O desenho do orbe.
  final CajuiVoiceOrbStyle style;

  /// O botão que oferece uma saída, quando a conversa pausa num problema.
  final String? offer;

  /// O cartão da resposta: com ele, o orbe sobe e encolhe (25/12/2026).
  final Widget? card;

  static const double _small = 112;

  @override
  Widget build(BuildContext context) {
    final motion = CajuiTheme.of(context).motionLevel;
    return CajuiTheme(
      data: CajuiThemeData.dark(motionLevel: motion),
      child: ColoredBox(
        color: CajuiDuskPalette.night,
        child: Padding(
          padding: const EdgeInsets.all(CajuiSpacing.lg),
          child: Builder(builder: _body),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Column(
      children: [
        _header(theme),
        if (card case final card?) ...[
          SizedBox.square(dimension: _small, child: _orb()),
          Expanded(child: SingleChildScrollView(child: card)),
        ] else
          Expanded(child: Center(child: _orb())),
        _caption(theme),
        if (offer case final offer?) ...[
          const SizedBox(height: CajuiSpacing.lg),
          CajuiButton(
            label: offer,
            variant: CajuiButtonVariant.ghost,
            onPressed: () {},
          ),
        ],
        const SizedBox(height: CajuiSpacing.xl),
        _controls(),
      ],
    );
  }

  Widget _orb() => AspectRatio(
    aspectRatio: 1,
    child: CajuiVoiceOrb(
      mood: mood,
      style: style,
      semanticLabel: 'Juju: $status',
    ),
  );

  Widget _header(CajuiThemeData theme) => Row(
    children: [
      Expanded(
        child: Text(
          'Conversa com a Juju',
          style: theme.typography.label.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
      ),
      CajuiPickerChip(
        label: 'Juju Flash',
        semanticLabel: 'Modelo da conversa por voz: Juju Flash. Trocar',
        onPressed: () {},
      ),
      const SizedBox(width: CajuiSpacing.sm),
      CajuiIconButton(
        icon: CajuiIconData.close,
        semanticLabel: 'Sair da conversa por voz',
        onPressed: () {},
      ),
    ],
  );

  Widget _status(CajuiThemeData theme) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const CajuiLoadingDots(color: CajuiDuskPalette.gold, semanticLabel: ''),
      const SizedBox(width: CajuiSpacing.sm),
      Text(
        status,
        style: theme.typography.label.copyWith(color: CajuiDuskPalette.gold),
      ),
    ],
  );

  Widget _caption(CajuiThemeData theme) => Column(
    children: [
      _status(theme),
      const SizedBox(height: CajuiSpacing.md),
      Text(
        spoken,
        textAlign: TextAlign.center,
        style: theme.typography.title.copyWith(
          color: theme.colors.text.primary,
        ),
      ),
      const SizedBox(height: CajuiSpacing.sm),
      Text(
        answer,
        textAlign: TextAlign.center,
        style: theme.typography.body.copyWith(color: theme.colors.text.muted),
      ),
      const SizedBox(height: CajuiSpacing.sm),
      Text(
        hint,
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    ],
  );

  Widget _controls() => Row(
    children: [
      Expanded(
        child: CajuiButton(
          label: 'Pausar',
          variant: CajuiButtonVariant.ghost,
          onPressed: () {},
        ),
      ),
      const SizedBox(width: CajuiSpacing.md),
      Expanded(
        child: CajuiButton(label: 'Sair', onPressed: () {}),
      ),
    ],
  );
}
