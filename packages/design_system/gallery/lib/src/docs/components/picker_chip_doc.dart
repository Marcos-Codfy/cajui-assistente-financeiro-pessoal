import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// A pílula que mostra o valor em uso e abre a lista para trocá-lo.
final ComponentDoc pickerChipDoc = ComponentDoc(
  name: 'Seletor em pílula',
  api: 'CajuiPickerChip',
  summary:
      'Mostra só o valor em uso, com a seta de quem abre uma lista. Na '
      'conversa com a Juju, é o modelo que responde.',
  example: (_) => const CajuiPickerChip(
    label: 'Juju Pro',
    semanticLabel: 'Modelo do chat: Juju Pro. Trocar',
    onPressed: _nothing,
  ),
  useWhen: const [
    'Para uma escolha rara num lugar apertado, como embaixo do campo da conversa.',
    'Quando o valor em uso precisa ficar à vista, e as outras opções não.',
  ],
  avoidWhen: const [
    'Num formulário: use o campo de escolha (CajuiSelectField), que tem rótulo e erro.',
    'Quando as opções são poucas e a troca é frequente: use a escolha em chips (CajuiChipRow).',
  ],
  states: [
    (
      label: 'Habilitado',
      api: 'onPressed: escolher',
      builder: (_) => const CajuiPickerChip(
        label: 'Inteligente',
        semanticLabel: 'Modelo do chat: Inteligente. Trocar',
        onPressed: _nothing,
      ),
    ),
    (
      label: 'Desabilitado',
      api: 'onPressed: null',
      builder: (_) => const CajuiPickerChip(
        label: 'Juju Flash',
        semanticLabel: 'Modelo do chat: Juju Flash',
        onPressed: null,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O valor em uso; longo demais, termina em reticências.',
    ),
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que se troca, o valor de agora e a ação.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Abre a lista. Nulo desabilita.',
    ),
  ],
  code: r'''
CajuiPickerChip(
  label: mode.label,
  semanticLabel: 'Modelo do chat: ${mode.label}. Trocar',
  onPressed: openModes,
)''',
  accessibility: const [
    'O alvo de toque tem 48 de altura, mesmo com a pílula mais baixa.',
    'O leitor de tela ouve o que se troca, e não só o valor: "Juju Pro" sozinho não diz nada.',
  ],
  rules: const [
    (
      good: 'Abra uma folha com a explicação de cada opção.',
      bad:
          'Trocar para a opção seguinte a cada toque, sem dizer quais existem.',
    ),
  ],
);
