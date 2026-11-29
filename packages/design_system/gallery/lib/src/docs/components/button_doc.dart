import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

DocSpecimen _variant(String label, CajuiButtonVariant variant, String text) => (
  label: label,
  api: 'variant: CajuiButtonVariant.${variant.name}',
  builder: (_) =>
      CajuiButton(label: text, variant: variant, onPressed: _nothing),
);

/// O botão: a ação de uma tela, de um cartão ou de um aviso.
final ComponentDoc buttonDoc = ComponentDoc(
  name: 'Botão',
  api: 'CajuiButton',
  summary:
      'A ação que a pessoa toma: lançar, salvar, confirmar. O rótulo diz o '
      'que acontece, com verbo e em até três palavras.',
  exampleWidth: 360,
  example: (_) => const CajuiButton(
    label: 'Gastei',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: _nothing,
  ),
  useWhen: const [
    'Para a ação principal da tela, presa ao pé, onde o polegar alcança.',
    'Para as saídas de um aviso ou de um cartão, no tamanho compacto.',
  ],
  avoidWhen: const [
    'Para ir a outra tela a partir de uma lista: use a linha de lista com seta (CajuiListRow).',
    'Para ligar e desligar uma opção: use o interruptor (CajuiSwitch).',
    'Só com ícone: use o botão de ícone (CajuiIconButton), que exige um nome para o leitor de tela.',
  ],
  variants: [
    _variant('Principal', CajuiButtonVariant.primary, 'Lançar'),
    _variant('Secundário', CajuiButtonVariant.secondary, 'Ver a conta'),
    _variant('Discreto', CajuiButtonVariant.ghost, 'Agora não'),
    _variant(
      'Destrutivo',
      CajuiButtonVariant.destructive,
      'Cancelar lançamento',
    ),
    (
      label: 'Compacto',
      api: 'size: CajuiButtonSize.compact',
      builder: (_) => const CajuiButton(
        label: 'Tentar de novo',
        size: CajuiButtonSize.compact,
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Com ícone',
      api: 'icon: CajuiIconData.plus',
      builder: (_) => const CajuiButton(
        label: 'Gastei',
        icon: CajuiIconData.plus,
        onPressed: _nothing,
      ),
    ),
  ],
  states: [
    (
      label: 'Desabilitado, dizendo o que falta',
      api: 'onPressed: null',
      builder: (_) =>
          const CajuiButton(label: 'Falta o valor', onPressed: null),
    ),
    (
      label: 'Carregando',
      api: 'loading: true',
      builder: (_) => const CajuiButton(
        label: 'Lançar',
        loading: true,
        onPressed: _nothing,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O texto do botão: verbo, em até três palavras.',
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
      byDefault: 'primary',
      meaning: 'O peso na tela: principal, secundário, discreto ou destrutivo.',
    ),
    (
      name: 'size',
      type: 'CajuiButtonSize',
      byDefault: 'regular (52 de altura)',
      meaning: 'compact tem 40 de altura, para dentro de cartão e aviso.',
    ),
    (
      name: 'icon',
      type: 'CajuiIconData?',
      byDefault: null,
      meaning:
          'Ícone decorativo antes do rótulo; o leitor de tela lê o rótulo.',
    ),
    (
      name: 'loading',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Troca o rótulo pelos pontos, mantém a largura e não dispara de novo.',
    ),
    (
      name: 'expand',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Ocupa toda a largura disponível.',
    ),
    (
      name: 'silent',
      type: 'bool',
      byDefault: 'false',
      meaning:
          'Não soa nem vibra ao toque: para a ação que tem som próprio logo '
          'depois, como a semente do lançamento.',
    ),
  ],
  code: '''
CajuiButton(
  label: 'Lançar',
  expand: true,
  loading: saving,
  onPressed: form.isComplete ? form.submit : null,
)''',
  accessibility: const [
    'O alvo de toque tem pelo menos 48 de altura, também no tamanho compacto.',
    'O foco do teclado aparece como anel, e Enter ou Espaço ativam o botão.',
    'O leitor de tela lê o rótulo e diz quando o botão está desabilitado.',
    'Carregando, o leitor de tela continua ouvindo o rótulo, e não os pontos.',
  ],
  rules: const [
    (
      good: 'Diga o que falta no próprio botão: "Falta o valor".',
      bad: 'Deixar o botão cinza e mudo, sem dizer por que não dá para tocar.',
    ),
    (
      good: 'Um botão principal por tela; as outras ações são secundárias.',
      bad: 'Dois botões principais lado a lado disputando a atenção.',
    ),
  ],
);
