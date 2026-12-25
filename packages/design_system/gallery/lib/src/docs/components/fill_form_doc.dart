import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';
import 'package:gallery/src/docs/samples/live_card_form.dart';

/// A ficha que se completa na conversa.
final ComponentDoc fillFormDoc = ComponentDoc(
  name: 'Ficha que se completa',
  api: 'CajuiFillForm',
  summary:
      'O cadastro que a Juju entendeu, desenhado. O que falta já abre pronto '
      'para escolher com um toque, em vez de virar mais uma pergunta.',
  exampleWidth: 360,
  example: (_) => const LiveCardForm(name: 'Jabuti'),
  useWhen: const [
    'Na conversa, quando a frase vira cadastro e falta ou pode mudar um dado.',
    'Quando a resposta é um dia, um valor ou uma opção: tocar é mais rápido que digitar.',
  ],
  avoidWhen: const [
    'Para confirmar algo que não se corrige ali, como apagar: use o cartão de confirmação (CajuiProposalCard).',
    'Para um cadastro longo, com mais de oito campos: abra a tela dele.',
  ],
  states: [
    (
      label: 'Tudo preenchido',
      api: 'onConfirm liberado',
      builder: (_) => const SizedBox(
        width: 340,
        child: LiveCardForm(name: 'Arara', closingDay: 3, dueDay: 10),
      ),
    ),
    (
      label: 'Guardando',
      api: 'isBusy: true',
      builder: (_) => SizedBox(
        width: 340,
        child: CajuiFillForm(
          title: 'Conta nova',
          fields: const [
            CajuiFillField(id: 'name', label: 'Nome', value: 'Internet'),
            CajuiFillField(id: 'due', label: 'Vencimento', value: 'dia 15'),
          ],
          confirmLabel: 'Guardar',
          onConfirm: () {},
          cancelLabel: 'Agora não',
          onCancel: () {},
          isBusy: true,
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'fields',
      type: 'List<CajuiFillField>',
      byDefault: null,
      meaning: 'Os dados, com o valor já escrito e a marca do que falta.',
    ),
    (
      name: 'openField, editor',
      type: 'String?, Widget?',
      byDefault: 'null',
      meaning: 'O campo aberto e como ele se preenche.',
    ),
    (
      name: 'onField',
      type: 'ValueChanged<String>?',
      byDefault: 'null',
      meaning: 'O toque num campo. Nulo trava a ficha.',
    ),
    (
      name: 'preview',
      type: 'Widget?',
      byDefault: 'null',
      meaning: 'O desenho do que se cadastra, como o cartão.',
    ),
    (
      name: 'isBusy',
      type: 'bool',
      byDefault: 'false',
      meaning: 'O toque está a caminho.',
    ),
    (
      name: 'isFramed',
      type: 'bool',
      byDefault: 'true',
      meaning: 'Se tem a moldura de cartão. Dentro da lista de vários, não.',
    ),
  ],
  code: '''
CajuiFillForm(
  title: 'Cartão novo',
  fields: form.fields,
  openField: form.firstMissing,
  onField: viewModel.open,
  editor: CajuiDayGrid(
    semanticLabel: 'Vencimento',
    onSelected: viewModel.setDueDay,
  ),
  confirmLabel: 'Guardar',
  onConfirm: form.isComplete ? viewModel.save : null,
  cancelLabel: 'Agora não',
  onCancel: viewModel.dismiss,
)''',
  accessibility: const [
    'Cada campo é um botão que diz o nome, o valor e se falta.',
    'Um toque duplo em "Guardar" não guarda duas vezes.',
    'No movimento reduzido, os campos abrem e fecham sem deslizar.',
  ],
  rules: const [
    (
      good: 'Abrir sozinho o primeiro dado que falta.',
      bad: 'Perguntar por texto um dia que se escolhe com um toque.',
    ),
  ],
);
