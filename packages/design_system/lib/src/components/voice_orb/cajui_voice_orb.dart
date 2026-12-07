import 'dart:async';
import 'dart:ui' as ui;

import 'package:design_system/src/components/voice_orb/cajui_voice_mood.dart';
import 'package:design_system/src/components/voice_orb/cajui_voice_orb_style.dart';
import 'package:design_system/src/components/voice_orb/voice_orb_motion.dart';
import 'package:design_system/src/components/voice_orb/voice_orb_painter.dart';
import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// O orbe da conversa por voz com a Juju (06/12/2026), em um dos cinco
/// desenhos de [CajuiVoiceOrbStyle] (07/12/2026).
///
/// Mostra em que pé a conversa está ([mood]) e reage à voz ([level], de 0 a
/// 1): a de quem fala, enquanto ouve, e a dela, enquanto fala. O dedo que
/// passa por cima puxa a borda, e o toque chama [onTap].
///
/// Roda na GPU, com o shader do desenho. Fora do nível completo de
/// movimento, tudo anda a um terço da velocidade e o dedo não puxa nada.
/// O estado precisa estar dito em texto ao lado: o orbe é enfeite para o
/// leitor de tela, que lê só [semanticLabel].
class CajuiVoiceOrb extends StatefulWidget {
  /// Cria o orbe.
  const new({
    required this.mood,
    required this.semanticLabel,
    this.level = 0,
    this.style = CajuiVoiceOrbStyle.standard,
    this.onTap,
    super.key,
  });

  /// Em que pé a conversa está.
  final CajuiVoiceMood mood;

  /// A voz agora, de 0 (silêncio) a 1 (alto). Falando com 0, o orbe imita
  /// uma voz sozinho.
  final double level;

  /// O que o leitor de tela diz do orbe, junto com o toque.
  final String semanticLabel;

  /// O desenho.
  final CajuiVoiceOrbStyle style;

  /// O toque no orbe. Sem ele, o orbe não é botão.
  final VoidCallback? onTap;

  /// Cada shader é compilado uma vez por app, só quando o desenho aparece
  /// pela primeira vez; sem ele, o orbe simples.
  static final _programs = <CajuiVoiceOrbStyle, Future<ui.FragmentProgram?>>{};

  static Future<ui.FragmentProgram?> _program(CajuiVoiceOrbStyle style) =>
      _programs.putIfAbsent(style, () => _load(style));

  static Future<ui.FragmentProgram?> _load(CajuiVoiceOrbStyle style) async {
    try {
      return await ui.FragmentProgram.fromAsset(style.asset);
    } on Object {
      return null;
    }
  }

  /// Volta a tentar carregar os shaders: só os testes precisam.
  @visibleForTesting
  static void reloadShader() => _programs.clear();

  @override
  State<CajuiVoiceOrb> createState() => _CajuiVoiceOrbState();
}

class _CajuiVoiceOrbState extends State<CajuiVoiceOrb>
    with SingleTickerProviderStateMixin {
  final _motion = VoiceOrbMotion();
  late final Ticker _ticker = createTicker(_tick);
  ui.FragmentShader? _shader;
  Duration _last = Duration.zero;
  Offset? _pointer;
  Size _size = Size.zero;

  /// Fora do nível completo, o tempo anda a um terço.
  static const double _calmSpeed = 1 / 3;

  @override
  void initState() {
    super.initState();
    unawaited(_attachShader());
    _ticker.start();
  }

  @override
  void didUpdateWidget(CajuiVoiceOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) unawaited(_attachShader());
  }

  /// Troca o shader pelo do desenho atual. Se o desenho mudou de novo
  /// enquanto carregava, o carregamento velho é descartado.
  Future<void> _attachShader() async {
    final style = widget.style;
    final program = await CajuiVoiceOrb._program(style);
    if (!mounted || style != widget.style) return;
    final old = _shader;
    setState(() => _shader = program?.fragmentShader());
    old?.dispose();
  }

  bool get _full => CajuiTheme.of(context).motionLevel == MotionLevel.full;

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // Falando sem volume de verdade, o orbe imita uma voz.
    final level = widget.mood == CajuiVoiceMood.speaking && widget.level == 0
        ? VoiceOrbMotion.murmur(_motion.time)
        : widget.level;
    _motion.advance(
      _full ? seconds : seconds * _calmSpeed,
      mood: widget.mood,
      targetLevel: level,
      pointerTarget: _full ? _pointer : null,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader?.dispose();
    _motion.dispose();
    super.dispose();
  }

  /// O ponto do dedo em coordenadas do orbe: o centro é 0, a borda do
  /// quadrado é 1.
  void _point(Offset local) {
    final half = _size.shortestSide / 2;
    if (half == 0) return;
    _pointer = (local - _size.center(Offset.zero)) / half;
  }

  @override
  Widget build(BuildContext context) {
    final orb = LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return CustomPaint(
          size: Size.infinite,
          painter: VoiceOrbPainter(motion: _motion, shader: _shader),
        );
      },
    );
    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: MouseRegion(
        onHover: (event) => _point(event.localPosition),
        onExit: (_) => _pointer = null,
        child: Listener(
          onPointerDown: (event) => _point(event.localPosition),
          onPointerMove: (event) => _point(event.localPosition),
          onPointerUp: (_) => _pointer = null,
          onPointerCancel: (_) => _pointer = null,
          child: GestureDetector(onTap: widget.onTap, child: orb),
        ),
      ),
    );
  }
}
