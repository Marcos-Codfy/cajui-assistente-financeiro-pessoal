import 'package:design_system/src/components/stepper/stepper_hold.dart';
import 'package:design_system/src/feedback/cajui_feedback_scope.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Um número pequeno que se ajusta sem teclado: o dia do vencimento, quantas
/// parcelas, quantas já foram pagas.
///
/// Segurar o botão faz o número correr, cada vez mais depressa. No limite, o
/// botão daquele lado desliga em vez de tocar e não fazer nada. O leitor de
/// tela pode ajustar pelo próprio número ou usar os dois botões.
class CajuiStepper extends StatefulWidget {
  /// Cria o contador [label], em [value].
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    this.helper,
    this.min = 0,
    this.max = 99,
    super.key,
  }) : assert(min <= max, 'O mínimo não pode passar do máximo.');

  /// O que se conta: "Quantas parcelas ao todo".
  final String label;

  /// A consequência do número, embaixo do nome: "3 já foram pagas".
  final String? helper;

  /// O número de agora. Fora dos limites, mostra o que veio, e o primeiro
  /// toque o traz de volta para dentro.
  final int value;

  /// Avisa o número novo, sempre entre [min] e [max].
  final ValueChanged<int> onChanged;

  /// O menor valor.
  final int min;

  /// O maior valor.
  final int max;

  @override
  State<CajuiStepper> createState() => _CajuiStepperState();
}

class _CajuiStepperState extends State<CajuiStepper> {
  late final StepperHold _hold = StepperHold(onStep: _repeat);

  /// Onde o dedo encostou. Se ele anda, a pessoa está rolando a tela.
  Offset? _down;

  static const _radius = BorderRadius.all(CajuiRadius.md);
  static const double _slop = 18;

  @override
  void dispose() {
    _hold.stop();
    super.dispose();
  }

  int _after(int by) => (widget.value + by).clamp(widget.min, widget.max);

  bool _canGo(int by) => _after(by) != widget.value;

  bool _step(int by) {
    if (!mounted || !_canGo(by)) return false;
    widget.onChanged(_after(by));
    return true;
  }

  bool _repeat(int by) {
    final moved = _step(by);
    if (moved) CajuiFeedbackScope.of(context).stepped();
    return moved;
  }

  void _tap(int by) {
    // Soltar depois de segurar também chega aqui como toque.
    if (_hold.ran) {
      _hold.ran = false;
      return;
    }
    _step(by);
  }

  void _onMove(PointerMoveEvent event) {
    final from = _down;
    if (from == null) return;
    if ((event.position - from).distance > _slop) _hold.stop();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      spacing: CajuiSpacing.md,
      children: [
        Expanded(child: ExcludeSemantics(child: _texts(context))),
        _control(context),
      ],
    ),
  );

  Widget _texts(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final helper = widget.helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: theme.typography.body),
        if (helper != null)
          Text(
            helper,
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
      ],
    );
  }

  Widget _control(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: CajuiTheme.of(context).colors.surface.sunken,
      borderRadius: _radius,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(CajuiIconData.minus, 'Diminuir', -1),
        _number(context),
        _button(CajuiIconData.plus, 'Aumentar', 1),
      ],
    ),
  );

  Widget _number(BuildContext context) {
    final (up, down) = (_canGo(1), _canGo(-1));
    final helper = widget.helper;
    return Semantics(
      container: true,
      label: helper == null ? widget.label : '${widget.label}, $helper',
      value: '${widget.value}',
      increasedValue: up ? '${_after(1)}' : null,
      decreasedValue: down ? '${_after(-1)}' : null,
      onIncrease: up ? () => _step(1) : null,
      onDecrease: down ? () => _step(-1) : null,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 32),
        child: _digits(context),
      ),
    );
  }

  Widget _digits(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      '${widget.value}',
      textAlign: TextAlign.center,
      style: theme.typography.amount.copyWith(color: theme.colors.text.primary),
    );
  }

  Widget _button(CajuiIconData icon, String verb, int by) => Listener(
    onPointerDown: (event) {
      _down = event.position;
      _hold.start(by);
    },
    onPointerMove: _onMove,
    onPointerUp: (_) => _hold.stop(),
    onPointerCancel: (_) => _hold.stop(),
    child: CajuiPressable(
      onPressed: _canGo(by) ? () => _tap(by) : null,
      radius: _radius,
      semanticLabel: '$verb: ${widget.label}',
      builder: (context, states) => _face(context, icon, states),
    ),
  );

  Widget _face(
    BuildContext context,
    CajuiIconData icon,
    Set<WidgetState> states,
  ) {
    final colors = CajuiTheme.of(context).colors;
    final off = states.contains(WidgetState.disabled);
    return SizedBox.square(
      dimension: CajuiSpacing.touchTarget,
      child: Center(
        child: CajuiIcon(
          icon,
          color: off ? colors.text.disabled : colors.action.primary,
        ),
      ),
    );
  }
}
