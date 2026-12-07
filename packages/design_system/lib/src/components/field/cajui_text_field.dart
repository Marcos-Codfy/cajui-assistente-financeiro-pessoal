import 'package:design_system/src/components/field/cajui_field_frame.dart';
import 'package:design_system/src/feedback/cajui_feedback_scope.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:design_system/src/tokens/semantic/cajui_colors.dart';
import 'package:flutter/material.dart'
    show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// O campo de texto do Cajui.
///
/// Por dentro usa o campo do Material, sem a aparência dele: edição de texto
/// — seleção, área de transferência, teclado virtual, leitor de tela — é o
/// tipo de coisa que se perde ao refazer do zero. Por fora, tudo vem dos
/// tokens, pela [CajuiFieldFrame].
///
/// Estados: repouso, sob o cursor, com foco, desabilitado e com erro.
class CajuiTextField extends StatefulWidget {
  /// Cria um campo com o rótulo [label].
  const new({
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.textInputAction,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.style,
    this.textAlign = TextAlign.start,
    this.trailing,
    super.key,
  });

  /// O nome do campo, sempre visível.
  final String label;

  /// Controla o texto. Sem ele, o campo cria o próprio.
  final TextEditingController? controller;

  /// Exemplo de preenchimento. Não substitui o rótulo.
  final String? hint;

  /// Texto de apoio.
  final String? helper;

  /// Mensagem de erro; presente, põe o campo no estado de erro.
  final String? error;

  /// Se aceita entrada.
  final bool enabled;

  /// Chamado a cada mudança do texto.
  final ValueChanged<String>? onChanged;

  /// Chamado quando a tecla de ação do teclado é apertada.
  final ValueChanged<String>? onSubmitted;

  /// O foco, quando quem chama precisa saber dele ou comandá-lo. Sem ele, o
  /// campo cria o próprio.
  final FocusNode? focusNode;

  /// A tecla de ação do teclado: enviar, procurar, ir para o próximo.
  final TextInputAction? textInputAction;

  /// O teclado virtual pedido.
  final TextInputType? keyboardType;

  /// Filtros e máscaras aplicados ao que é digitado.
  final List<TextInputFormatter>? inputFormatters;

  /// O teto de caracteres. O que passa dele não entra no campo: é melhor
  /// parar a digitação do que o servidor recusar o texto depois, calado.
  final int? maxLength;

  /// O estilo do texto digitado. Por padrão, `body`.
  final TextStyle? style;

  /// O alinhamento do texto digitado.
  final TextAlign textAlign;

  /// Um botão dentro do campo, à direita do texto: o microfone da conversa
  /// com a Juju (07/12/2026). Fica dentro da moldura, centrado com o texto.
  final Widget? trailing;

  @override
  State<CajuiTextField> createState() => _CajuiTextFieldState();
}

class _CajuiTextFieldState extends State<CajuiTextField> {
  /// O foco de fora, quando existe; senão, um próprio. Quem cria, destrói —
  /// descartar o foco de outro derrubaria a tela de quem o mantém.
  late final FocusNode _own = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _own;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CajuiFieldFrame(
        label: widget.label,
        helper: widget.helper,
        error: widget.error,
        focused: _focus.hasFocus,
        hovered: _hovered,
        enabled: widget.enabled,
        child: _withTrailing(
          Semantics(label: widget.label, child: _input(context)),
        ),
      ),
    );
  }

  Widget _withTrailing(Widget input) {
    final trailing = widget.trailing;
    if (trailing == null) return input;
    return Row(
      children: [
        Expanded(child: input),
        trailing,
      ],
    );
  }

  /// Cada tecla soa (`CajuiFeedback.keyTyped`). O `onChanged` do campo só
  /// dispara no que a pessoa digita: texto posto pelo app não faz som.
  void _changed(String text) {
    CajuiFeedbackScope.of(context).keyTyped();
    widget.onChanged?.call(text);
  }

  Widget _input(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final colors = theme.colors;
    final base = widget.style ?? theme.typography.body;
    final ink = widget.enabled ? colors.text.primary : colors.text.disabled;
    // O texto fica no meio da caixa: a mesma margem em cima e embaixo, e a
    // moldura centra o campo. Antes, a altura mínima esticava o campo para
    // baixo da linha, e o texto ficava colado no topo (dono, 07/12/2026).
    // Com a linha do corpo, a margem leva o campo aos 48 dp do alvo de
    // toque; com a fonte maior, passa disso.
    return Material(
      type: MaterialType.transparency,
      child: _textField(base, ink, colors),
    );
  }

  Widget _textField(TextStyle base, Color ink, CajuiColors colors) => TextField(
    textAlignVertical: TextAlignVertical.center,
    controller: widget.controller,
    focusNode: _focus,
    enabled: widget.enabled,
    onChanged: _changed,
    onSubmitted: widget.onSubmitted,
    textInputAction: widget.textInputAction,
    keyboardType: widget.keyboardType,
    inputFormatters: _formatters,
    textAlign: widget.textAlign,
    style: base.copyWith(color: ink),
    cursorColor: colors.action.primary,
    decoration: InputDecoration(
      isDense: true,
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: CajuiSpacing.md),
      hintText: widget.hint,
      hintStyle: base.copyWith(color: colors.text.faint),
    ),
  );

  List<TextInputFormatter> get _formatters => [
    ...?widget.inputFormatters,
    if (widget.maxLength case final max?) LengthLimitingTextInputFormatter(max),
  ];
}
