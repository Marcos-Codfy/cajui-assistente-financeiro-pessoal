import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

DocSpecimen _variant(String label, CajuiButtonVariant variant) => (
  label: label,
  api: 'variant: CajuiButtonVariant.${variant.name}',
  builder: (_) => CajuiIconButton(
    icon: CajuiIconData.share,
    semanticLabel: 'Compartilhar o extrato',
    variant: variant,
    onPressed: _nothing,
  ),
);

/// O botão de ícone: a ação pequena e repetida, como fechar ou compartilhar.
final ComponentDoc iconButtonDoc = ComponentDoc(
  name: 'Botão de ícone',
  api: 'CajuiIconButton',
  summary:
      'Uma ação desenhada só com ícone, para onde não cabe rótulo: fechar, '
      'compartilhar, tirar foto. Com caption, ganha o nome curto embaixo.',
  example: (_) => const CajuiIconButton(
    icon: CajuiIconData.camera,
    semanticLabel: 'Lançar pela foto do comprovante',
    caption: 'Foto',
    onPressed: _nothing,
  ),
  useWhen: const [
    'Para ações de cabeçalho ou de barra que todo mundo reconhece: fechar, voltar, compartilhar.',
    'Para uma fileira de atalhos de lançamento, com caption: "Foto", "Voz", "Extrato".',
  ],
  avoidWhen: const [
    'Para a ação principal da tela: use o botão (CajuiButton), com verbo no rótulo.',
    'Quando o ícone não é óbvio e não há caption: use o botão com rótulo (CajuiButton).',
    'Para ligar e desligar o som: use o interruptor (CajuiSwitch), que mostra o estado.',
  ],
  variants: [
    _variant('Discreto (padrão)', CajuiButtonVariant.ghost),
    _variant('Secundário', CajuiButtonVariant.secondary),
    _variant('Principal', CajuiButtonVariant.primary),
    (
      label: 'Com nome embaixo',
      api: "caption: 'Ajustes'",
      builder: (_) => const CajuiIconButton(
        icon: CajuiIconData.gear,
        semanticLabel: 'Abrir os ajustes',
        caption: 'Ajustes',
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Com contagem',
      api: 'badge: 2',
      builder: (_) => const CajuiIconButton(
        icon: CajuiIconData.bell,
        semanticLabel: 'Ver 2 avisos',
        caption: 'Avisos',
        badge: 2,
        onPressed: _nothing,
      ),
    ),
  ],
  states: [
    (
      label: 'Habilitado',
      api: 'onPressed: fechar',
      builder: (_) => const CajuiIconButton(
        icon: CajuiIconData.close,
        semanticLabel: 'Fechar',
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Desabilitado',
      api: 'onPressed: null',
      builder: (_) => const CajuiIconButton(
        icon: CajuiIconData.share,
        semanticLabel: 'Compartilhar o extrato',
        onPressed: null,
      ),
    ),
  ],
  props: const [
    (
      name: 'icon',
      type: 'CajuiIconData',
      byDefault: null,
      meaning: 'O desenho do botão, do conjunto de ícones do Cajui.',
    ),
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning:
          'Obrigatório: o que o botão faz, para o leitor de tela. Sem texto '
          'à vista, é o único nome que ele tem.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'O que acontece ao ativar. Nulo desabilita o botão.',
    ),
    (
      name: 'variant',
      type: 'CajuiButtonVariant',
      byDefault: 'ghost',
      meaning: 'O peso na tela; discreto por padrão, para não competir.',
    ),
    (
      name: 'caption',
      type: 'String?',
      byDefault: null,
      meaning:
          'O nome curto escrito embaixo do ícone: "Foto", "Ajustes". O leitor '
          'de tela não o repete, porque já ouve o semanticLabel.',
    ),
    (
      name: 'badge',
      type: 'int',
      byDefault: '0',
      meaning:
          'Quantas coisas esperam ali, no canto do ícone; acima de nove, '
          '"9+". Diga o número também no semanticLabel.',
    ),
  ],
  code: '''
CajuiIconButton(
  icon: CajuiIconData.camera,
  semanticLabel: 'Lançar pela foto do comprovante',
  caption: 'Foto',
  onPressed: openCamera,
)''',
  accessibility: const [
    'O alvo de toque é de 48 por 48, mesmo com o ícone menor.',
    'O semanticLabel é obrigatório no construtor: não há como esquecer o nome.',
    'O caption fica fora da árvore de acessibilidade, para não ser lido duas vezes.',
    'Quem usa precisa escrever o semanticLabel como ação completa: "Fechar o extrato", e não "X".',
  ],
  rules: const [
    (
      good: 'Ponha caption quando o ícone não for universal: "Foto", "Voz".',
      bad: 'Uma fileira de ícones sem nome, que obriga a lembrar o que cada um faz.',
    ),
    (
      good: 'Escreva o semanticLabel com verbo e objeto: "Compartilhar o extrato".',
      bad: 'Repetir o nome do desenho no semanticLabel: "Ícone de câmera".',
    ),
  ],
);
