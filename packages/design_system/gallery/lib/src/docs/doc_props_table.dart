import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// A tabela de propriedades: nome, tipo, padrão e para que serve.
///
/// Numa tela estreita, a tabela de quatro colunas espremeria o texto até
/// não caber; por isso cada propriedade vira um bloco, com o nome e o tipo
/// em cima e o resto embaixo. O conteúdo é o mesmo da tabela larga.
class DocPropsTable extends StatelessWidget {
  /// Cria a tabela de [props].
  const new({required this.props, super.key});

  /// As propriedades, na ordem do construtor.
  final List<DocProp> props;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, prop) in props.indexed) ...[
          if (index > 0) _rule(theme),
          _prop(theme, prop),
        ],
      ],
    );
  }

  Widget _rule(CajuiThemeData theme) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.sm),
    child: SizedBox(
      height: 1,
      child: ColoredBox(color: theme.colors.border.subtle),
    ),
  );

  /// O nome em destaque e o tipo ao lado, miúdo.
  Widget _name(CajuiThemeData theme, DocProp prop) => Text.rich(
    TextSpan(
      text: prop.name,
      style: theme.typography.bodyStrong.copyWith(
        color: theme.colors.text.primary,
      ),
      children: [
        TextSpan(
          text: '  ${prop.type}',
          style: theme.typography.caption.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
      ],
    ),
  );

  Widget _prop(CajuiThemeData theme, DocProp prop) {
    final muted = theme.colors.text.muted;
    final byDefault = prop.byDefault;
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.xs,
        children: [
          _name(theme, prop),
          Text(
            byDefault == null
                ? prop.meaning
                : '${prop.meaning} Padrão: $byDefault.',
            style: theme.typography.body.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
