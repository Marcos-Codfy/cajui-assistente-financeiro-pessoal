import 'package:gallery/src/docs/component_doc.dart';
import 'package:gallery/src/docs/samples/live_batch.dart';

/// Vários cadastros confirmados juntos.
final ComponentDoc batchCardDoc = ComponentDoc(
  name: 'Vários de uma vez',
  api: 'CajuiBatchCard',
  summary:
      'Os cadastros ditos numa frase só, um por linha. Confirma tudo junto, '
      'ou abre um para corrigir, guardar sozinho ou tirar.',
  exampleWidth: 360,
  example: (_) => const LiveBatch(),
  useWhen: const [
    'Quando uma frase traz dois cadastros ou mais.',
    'Quando cada item pode ser corrigido antes do sim.',
  ],
  avoidWhen: const [
    'Para um item só: use a ficha que se completa (CajuiFillForm).',
    'Para uma lista que só se lê: use as linhas de lista (CajuiListRow).',
  ],
  props: const [
    (
      name: 'children',
      type: 'List<Widget>',
      byDefault: null,
      meaning: 'As linhas, uma CajuiBatchRow por cadastro.',
    ),
    (
      name: 'onConfirm, onCancel',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Guardar tudo ou nenhum. Nulo enquanto falta um dado.',
    ),
    (
      name: 'isBusy',
      type: 'bool',
      byDefault: 'false',
      meaning: 'O toque está a caminho.',
    ),
    (
      name: 'isDestructive',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Confirmar apaga: o botão muda de cor.',
    ),
  ],
  code: '''
CajuiBatchCard(
  title: '2 para guardar',
  confirmLabel: 'Guardar tudo',
  onConfirm: batch.isComplete ? viewModel.saveAll : null,
  cancelLabel: 'Nenhum',
  onCancel: viewModel.dismissAll,
  children: [
    for (final item in batch.items)
      CajuiBatchRow(
        title: item.name,
        subtitle: item.summary,
        isReady: item.isComplete,
        isOpen: batch.open == item.id,
        onPressed: () => viewModel.toggle(item.id),
        child: ItemForm(item),
      ),
  ],
)''',
  accessibility: const [
    'Cada linha diz o nome, o que falta e se está aberta.',
    'O que está pronto tem um sinal e uma frase: a cor não fala sozinha.',
  ],
  rules: const [
    (
      good: 'Dizer na linha fechada o que falta: "Falta: vencimento".',
      bad: 'Travar "Guardar tudo" sem dizer por quê.',
    ),
  ],
);
