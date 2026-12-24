import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _picked(bool _) {}

/// A escolha de categoria da zona média de confiança: três candidatas e
/// nenhuma marcada, para a pessoa decidir com um toque.
class _CategoryChoice extends StatefulWidget {
  const new();

  @override
  State<_CategoryChoice> createState() => _CategoryChoiceState();
}

class _CategoryChoiceState extends State<_CategoryChoice> {
  static const _options = ['Mercado', 'Padaria', 'Farmácia'];
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: CajuiSpacing.sm,
      runSpacing: CajuiSpacing.sm,
      children: [
        for (final option in _options)
          CajuiChip(
            label: option,
            selected: option == _chosen,
            onSelected: (on) => setState(() => _chosen = on ? option : null),
          ),
      ],
    );
  }
}

/// O chip: uma escolha curta entre poucas, à vista, sem abrir lista.
final ComponentDoc chipDoc = ComponentDoc(
  name: 'Chip',
  api: 'CajuiChip',
  summary:
      'Uma opção curta que se marca com um toque: categoria candidata, '
      'filtro do extrato, forma de pagamento. Marcado, ganha o visto.',
  example: (_) => const _CategoryChoice(),
  useWhen: const [
    'Para sugerir de duas a quatro categorias quando o Cajui não tem certeza.',
    'Para filtros do extrato que se combinam: "Cartão", "Vale", "Pix".',
  ],
  avoidWhen: const [
    'Para escolher entre muitas opções: use o campo de escolha (CajuiSelectField) com a lista (CajuiOptionList).',
    'Para uma escolha única em que sempre há uma marcada: use a escolha em chips (CajuiChipRow).',
    'Para uma opção que liga e desliga um ajuste: use o interruptor (CajuiSwitch).',
    'Para disparar uma ação, como "Lançar": use o botão (CajuiButton).',
  ],
  variants: [
    (
      label: 'Sugestão já marcada (zona alta)',
      api: 'selected: true',
      builder: (_) => const CajuiChip(
        label: 'Mercado',
        selected: true,
        onSelected: _picked,
      ),
    ),
    (
      label: 'Candidata sem marca (zona média)',
      api: 'selected: false',
      builder: (_) => const CajuiChip(
        label: 'Padaria',
        selected: false,
        onSelected: _picked,
      ),
    ),
  ],
  states: [
    (
      label: 'Repouso',
      api: 'selected: false',
      builder: (_) => const CajuiChip(
        label: 'Cartão',
        selected: false,
        onSelected: _picked,
      ),
    ),
    (
      label: 'Selecionado',
      api: 'selected: true',
      builder: (_) =>
          const CajuiChip(label: 'Cartão', selected: true, onSelected: _picked),
    ),
    (
      label: 'Desabilitado',
      api: 'onSelected: null',
      builder: (_) => const CajuiChip(
        label: 'Vale alimentação',
        selected: false,
        onSelected: null,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O texto do chip; longo demais, termina em reticências.',
    ),
    (
      name: 'selected',
      type: 'bool',
      byDefault: null,
      meaning: 'Se está marcado. Quem usa guarda o estado.',
    ),
    (
      name: 'onSelected',
      type: 'ValueChanged<bool>?',
      byDefault: null,
      meaning: 'Chamado com o novo valor ao tocar. Nulo desabilita o chip.',
    ),
    (
      name: 'exclusive',
      type: 'bool',
      byDefault: 'false',
      meaning:
          'O chip é uma opção entre outras, e não uma chave: muda o som e o '
          'que o leitor de tela diz. O CajuiChipRow já liga.',
    ),
  ],
  code: '''
CajuiChip(
  label: 'Mercado',
  selected: category == 'Mercado',
  onSelected: (on) => pick(on ? 'Mercado' : null),
)''',
  accessibility: const [
    'Marcado não é dito só pela cor: o chip ganha o visto antes do texto.',
    'O leitor de tela ouve o rótulo e o estado de marcado, como numa alternância.',
    'Em repouso o chip tem contorno, para ter limite visível sobre o fundo claro.',
    'Quem usa precisa dar a cada chip um rótulo distinto: dois "Outros" na mesma fileira confundem.',
  ],
  rules: const [
    (
      good: 'Na dúvida, mostre as candidatas sem nenhuma marcada.',
      bad: 'Marcar um palpite fraco e deixar a pessoa salvar sem perceber.',
    ),
    (
      good: 'Rótulos de uma ou duas palavras: "Mercado", "Vale".',
      bad: 'Uma frase dentro do chip, cortada em reticências.',
    ),
  ],
);
