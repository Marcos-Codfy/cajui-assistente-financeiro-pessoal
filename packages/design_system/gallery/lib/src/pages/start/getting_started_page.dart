import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/doc_code_block.dart';
import 'package:gallery/src/shell/gallery_page.dart';
import 'package:gallery/src/shell/gallery_section.dart';

/// "Como usar": o design system num app Flutter, do pubspec ao primeiro
/// componente, como a página de primeiros passos dos design systems de
/// empresa.
class GettingStartedPage extends StatelessWidget {
  /// Cria a página.
  const new({super.key});

  static const _steps = [
    (
      'Instale o pacote',
      'O design system é um pacote Dart do próprio repositório. O app o usa '
          'pelo caminho, e não por uma versão publicada.',
      '''
# app/pubspec.yaml
dependencies:
  design_system:
    path: ../packages/design_system''',
    ),
    (
      'Ponha o tema e o retorno sensorial na raiz',
      'O CajuiAppSurface entrega o tema (claro ou escuro), o som e a '
          'vibração a todas as telas. Sem ele, os componentes não têm de onde '
          'ler cor nem para onde mandar o som do toque.',
      '''
WidgetsApp(
  color: CajuiThemeData.light().colors.surface.base,
  builder: (context, child) => CajuiAppSurface(
    theme: CajuiAppSurface.themeOf(context, dark: false),
    feedback: feedback, // som e vibração
    child: child!,
  ),
  home: const PainelPage(),
)''',
    ),
    (
      'Use os tokens, nunca valor solto',
      'Cor, tipo, espaço, raio e duração vêm do tema e dos tokens. O '
          'verificador do projeto reprova Color(), TextStyle() e Duration() '
          'escritos à mão numa tela: trocar a cor de um botão é mudar um token.',
      '''
final theme = CajuiTheme.of(context);
Text(
  'Renda do mês',
  style: theme.typography.label.copyWith(
    color: theme.colors.text.muted,
  ),
);
const SizedBox(height: CajuiSpacing.lg);''',
    ),
    (
      'Monte a tela com os componentes',
      'Cada componente tem uma página nesta gallery, com as propriedades, '
          'os estados, o código e o que fazer e evitar.',
      '''
CajuiScreen(
  title: 'Lançamentos',
  onBack: context.back,
  footer: CajuiButton(label: 'Gastei', onPressed: openForm),
  children: [
    for (final entry in entries)
      CajuiListRow(
        title: entry.description,
        trailing: CajuiAmountText(entry.cents),
        semanticLabel: entry.description,
        onPressed: () => open(entry),
      ),
  ],
)''',
    ),
  ];

  @override
  Widget build(BuildContext context) => GalleryPage(
    title: 'Como usar',
    lead:
        'O design system do Cajui é um pacote Flutter: tema claro e escuro, '
        'tokens de cor, tipo, espaço, movimento e som, e os componentes. Estes '
        'são os passos para usar num app.',
    sections: [
      for (final (index, (title, why, code)) in _steps.indexed)
        GallerySection(
          title: '${index + 1}. $title',
          description: why,
          child: DocCodeBlock(code: code),
        ),
    ],
  );
}
