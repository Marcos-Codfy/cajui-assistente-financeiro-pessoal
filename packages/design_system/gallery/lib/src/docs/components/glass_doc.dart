import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// O texto sobre o vidro vai sempre na cor `brand.sheen`: a aurora é noite
/// nos dois temas, e a cor comum de texto sumiria nela.
Widget _sheenText(BuildContext context, String text, {bool strong = false}) {
  final theme = CajuiTheme.of(context);
  final style = strong ? theme.typography.headline : theme.typography.body;
  return Text(text, style: style.copyWith(color: theme.colors.brand.sheen));
}

/// O widget da tela inicial em miniatura: aurora, vidro e a esfera saindo
/// do painel, como o aparelho mostra.
Widget _widgetReplica(BuildContext context) => SizedBox(
  height: 180,
  child: CajuiAurora(
    child: Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(CajuiSpacing.lg),
            child: CajuiGlassPanel(
              padding: const EdgeInsets.all(CajuiSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: CajuiSpacing.xs,
                children: [
                  _sheenText(context, 'Sobram no mês'),
                  _sheenText(context, r'R$ 329,50', strong: true),
                ],
              ),
            ),
          ),
        ),
        const Positioned(top: 4, right: 12, child: CajuiOrb(size: 44)),
      ],
    ),
  ),
);

Widget _onAurora(Widget child) => SizedBox(
  width: 220,
  height: 140,
  child: CajuiAurora(child: Center(child: child)),
);

/// O brilho que acende e apaga: mostra a festa de uma vez ao passar a boa
/// notícia, e o silêncio quando ela some.
class _GlowDemo extends StatefulWidget {
  const new();

  @override
  State<_GlowDemo> createState() => _GlowDemoState();
}

class _GlowDemoState extends State<_GlowDemo> {
  bool _good = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: CajuiSpacing.lg,
    children: [
      CajuiGlow(
        active: _good,
        child: CajuiCard(
          child: Text(
            _good
                ? r'O mês fechou: sobraram R$ 329,50.'
                : r'Faltam R$ 40,00 para fechar.',
            style: CajuiTheme.of(context).typography.body,
          ),
        ),
      ),
      CajuiButton(
        label: _good ? 'Voltar a faltar' : 'Fechar o mês',
        size: CajuiButtonSize.compact,
        variant: CajuiButtonVariant.secondary,
        onPressed: () => setState(() => _good = !_good),
      ),
    ],
  );
}

/// O vidro e a aurora: o fundo, o painel, a esfera e o brilho de boa notícia.
final ComponentDoc glassDoc = ComponentDoc(
  name: 'Vidro e aurora',
  api: 'CajuiGlassPanel',
  summary:
      'A família do widget da tela inicial: a aurora do Cerrado à noite '
      '(CajuiAurora), o vidro fosco por cima (CajuiGlassPanel) e a esfera de '
      'luz (CajuiOrb). O brilho (CajuiGlow) acende em volta de um bloco '
      'quando ele vira boa notícia.',
  exampleWidth: 340,
  example: _widgetReplica,
  useWhen: const [
    'Aurora, vidro e esfera no widget da tela inicial e na réplica dele no app.',
    'O brilho em volta do bloco que acabou de virar boa notícia: o mês que fechou.',
  ],
  avoidWhen: const [
    'Vidro fora da aurora: sem o fundo difuso ele não parece fosco; use o cartão (CajuiCard).',
    'Aurora como fundo de tela comum: ela é noite fixa e briga com o tema claro; use CajuiScreen.',
    'Brilho para chamar atenção a um problema: má notícia entra em silêncio, com o aviso (CajuiNotice).',
  ],
  variants: [
    (
      label: 'Aurora',
      api: 'CajuiAurora(child)',
      builder: (_) => _onAurora(const SizedBox.shrink()),
    ),
    (
      label: 'Vidro',
      api: 'CajuiGlassPanel(child)',
      builder: (context) =>
          _onAurora(CajuiGlassPanel(child: _sheenText(context, 'Gastei hoje'))),
    ),
    (
      label: 'Vidro redondo',
      api: 'round: true',
      builder: (context) => _onAurora(
        CajuiGlassPanel(round: true, child: _sheenText(context, '+')),
      ),
    ),
    (
      label: 'Esfera de fruto',
      api: 'tone: CajuiOrbTone.fruit',
      builder: (_) => _onAurora(const CajuiOrb(size: 56)),
    ),
    (
      label: 'Esfera de vereda',
      api: 'tone: CajuiOrbTone.vereda',
      builder: (_) =>
          _onAurora(const CajuiOrb(size: 56, tone: CajuiOrbTone.vereda)),
    ),
  ],
  states: [
    (
      label: 'Brilho aceso',
      api: 'CajuiGlow(active: true)',
      builder: (context) => SizedBox(
        width: 280,
        child: CajuiGlow(
          active: true,
          child: CajuiCard(
            child: Text(
              'O mês coube no plano.',
              style: CajuiTheme.of(context).typography.body,
            ),
          ),
        ),
      ),
    ),
    (
      label: 'Brilho que acende ao virar boa notícia',
      api: 'active: false → true',
      builder: (_) => const SizedBox(width: 280, child: _GlowDemo()),
    ),
  ],
  props: const [
    (
      name: 'child',
      type: 'Widget',
      byDefault: null,
      meaning: 'O conteúdo do vidro; texto nele na cor brand.sheen.',
    ),
    (
      name: 'padding',
      type: 'EdgeInsetsGeometry',
      byDefault: 'EdgeInsets.all(CajuiSpacing.md)',
      meaning: 'O respiro por dentro do vidro.',
    ),
    (
      name: 'radius',
      type: 'Radius',
      byDefault: 'CajuiRadius.lg',
      meaning: 'O canto do vidro, quando não é redondo.',
    ),
    (
      name: 'round',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Vidro redondo: o botão de vidro do widget.',
    ),
    (
      name: 'CajuiAurora.child',
      type: 'Widget',
      byDefault: null,
      meaning: 'O que fica por cima da aurora.',
    ),
    (
      name: 'CajuiAurora.radius',
      type: 'Radius',
      byDefault: 'CajuiRadius.xl',
      meaning: 'O canto da aurora.',
    ),
    (
      name: 'CajuiOrb.size',
      type: 'double',
      byDefault: '40',
      meaning: 'O diâmetro da esfera.',
    ),
    (
      name: 'CajuiOrb.tone',
      type: 'CajuiOrbTone',
      byDefault: 'fruit',
      meaning: 'fruit, do dourado ao terracota, ou vereda, verde-água.',
    ),
    (
      name: 'CajuiGlow.active',
      type: 'bool',
      byDefault: null,
      meaning: 'Se a notícia é boa agora. De falso a verdadeiro, roda a festa uma vez.',
    ),
    (
      name: 'CajuiGlow.child',
      type: 'Widget',
      byDefault: null,
      meaning: 'O bloco que brilha; a boa notícia precisa estar escrita nele.',
    ),
    (
      name: 'CajuiGlow.celebrateOnAppear',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Faz a festa também quando o bloco já nasce bom. Só para notícia nova.',
    ),
    (
      name: 'CajuiGlow.borderRadius',
      type: 'BorderRadius',
      byDefault: 'BorderRadius.all(CajuiRadius.xl)',
      meaning: 'O canto do bloco, que o halo acompanha.',
    ),
  ],
  code: '''
CajuiAurora(
  child: Stack(
    children: [
      CajuiGlassPanel(
        child: Text(
          'Sobram no mês',
          style: theme.typography.body.copyWith(
            color: theme.colors.brand.sheen,
          ),
        ),
      ),
      const Positioned(top: 4, right: 12, child: CajuiOrb()),
    ],
  ),
)''',
  accessibility: const [
    'Aurora, vidro e esfera são enfeite: a esfera não tem nome para o leitor de tela.',
    'O brilho também não é percebido pelo leitor; a boa notícia tem de estar em texto no bloco.',
    'A festa do brilho dura 600 ms, roda uma vez e nunca em laço; fora do movimento completo, só o halo calmo aparece.',
    'Quem usa precisa pôr o texto do vidro em brand.sheen, para o contraste valer nos dois temas.',
  ],
  rules: const [
    (
      good: 'Ponha o vidro sempre sobre a aurora, que já é difusa.',
      bad: 'Pôr o vidro sobre uma foto ou uma lista, onde ele vira um véu sem contraste.',
    ),
    (
      good: 'Ligue celebrateOnAppear só quando a boa notícia é nova.',
      bad:
          'Festejar toda vez que a tela abre, até a festa não dizer mais nada.',
    ),
  ],
);
