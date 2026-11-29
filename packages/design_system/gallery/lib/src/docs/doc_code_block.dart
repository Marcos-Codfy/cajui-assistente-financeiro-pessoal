import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';

/// O trecho de código do componente, pronto para copiar.
///
/// O design system não tem fonte monoespaçada, e não ganha uma só para a
/// gallery: o código sai na fonte monoespaçada do sistema, e onde ela não
/// existir, na do app. O "Copiar" põe o trecho inteiro na área de
/// transferência, como nos design systems de empresa.
class DocCodeBlock extends StatefulWidget {
  /// Cria o bloco com [code].
  const new({required this.code, super.key});

  /// O código, já indentado.
  final String code;

  @override
  State<DocCodeBlock> createState() => _DocCodeBlockState();
}

class _DocCodeBlockState extends State<DocCodeBlock> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (mounted) setState(() => _copied = true);
  }

  Widget _code(CajuiThemeData theme) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Text(
      widget.code,
      style: theme.typography.caption.copyWith(
        color: theme.colors.text.primary,
        fontFamily: 'monospace',
        height: 1.5,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return CajuiCard(
      sunken: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CajuiSpacing.md,
        children: [
          _code(theme),
          Align(
            alignment: Alignment.centerRight,
            child: CajuiButton(
              label: _copied ? 'Copiado' : 'Copiar o código',
              variant: CajuiButtonVariant.secondary,
              size: CajuiButtonSize.compact,
              onPressed: _copy,
            ),
          ),
        ],
      ),
    );
  }
}
