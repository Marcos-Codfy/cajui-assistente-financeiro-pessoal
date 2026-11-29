import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';
import 'package:gallery/src/docs/doc_code_block.dart';
import 'package:gallery/src/docs/doc_props_table.dart';
import 'package:gallery/src/docs/doc_rules.dart';
import 'package:gallery/src/shell/gallery_page.dart';
import 'package:gallery/src/shell/gallery_section.dart';
import 'package:gallery/src/shell/gallery_specimen.dart';
import 'package:gallery/src/shell/gallery_specimens.dart';

/// A página de um componente, a mesma para todos, na ordem dos design
/// systems de empresa: exemplo vivo, quando usar, variações, estados,
/// propriedades, código, acessibilidade e faça e evite.
///
/// Seção sem conteúdo não aparece: um componente sem variações não ganha um
/// título "Variações" vazio.
class ComponentDocPage extends StatelessWidget {
  /// Cria a página de [doc].
  const new({required this.doc, super.key});

  /// O componente.
  final ComponentDoc doc;

  @override
  Widget build(BuildContext context) => GalleryPage(
    title: doc.name,
    lead: '${doc.summary} No código: ${doc.api}.',
    sections: [
      _example(),
      ?_usage(context),
      ?_specimens('Variações', doc.variants),
      ?_specimens('Estados', doc.states),
      GallerySection(
        title: 'Propriedades',
        description: 'Os parâmetros do construtor de ${doc.api}.',
        child: DocPropsTable(props: doc.props),
      ),
      GallerySection(
        title: 'Código',
        child: DocCodeBlock(code: doc.code),
      ),
      ?_list(context, 'Acessibilidade', doc.accessibility),
      if (doc.rules.isNotEmpty)
        GallerySection(
          title: 'Faça e evite',
          child: DocRules(rules: doc.rules),
        ),
    ],
  );

  Widget _example() => GallerySection(
    title: 'Exemplo',
    description: 'Ao vivo: toque, passe o mouse e navegue com Tab.',
    child: SizedBox(
      width: doc.exampleWidth,
      child: Builder(builder: doc.example),
    ),
  );

  Widget? _usage(BuildContext context) {
    if (doc.useWhen.isEmpty && doc.avoidWhen.isEmpty) return null;
    return GallerySection(
      title: 'Quando usar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.md,
        children: [
          ..._bullets(context, doc.useWhen),
          if (doc.avoidWhen.isNotEmpty) ...[
            _label(context, 'Quando não usar'),
            ..._bullets(context, doc.avoidWhen),
          ],
        ],
      ),
    );
  }

  static Widget? _specimens(String title, List<DocSpecimen> items) {
    if (items.isEmpty) return null;
    return GallerySection(
      title: title,
      child: GallerySpecimens(
        children: [
          for (final item in items)
            GallerySpecimen(
              state: item.label,
              token: item.api,
              child: Builder(builder: item.builder),
            ),
        ],
      ),
    );
  }

  static Widget? _list(BuildContext context, String title, List<String> items) {
    if (items.isEmpty) return null;
    return GallerySection(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.sm,
        children: _bullets(context, items),
      ),
    );
  }

  static Widget _label(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Text(
      text,
      style: theme.typography.bodyStrong.copyWith(
        color: theme.colors.text.primary,
      ),
    );
  }

  static List<Widget> _bullets(BuildContext context, List<String> items) {
    final theme = CajuiTheme.of(context);
    final style = theme.typography.body.copyWith(
      color: theme.colors.text.muted,
    );
    return [
      for (final item in items)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CajuiSpacing.sm,
          children: [
            Text('•', style: style),
            Expanded(child: Text(item, style: style)),
          ],
        ),
    ];
  }
}
