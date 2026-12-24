import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _sized(Widget child) => SizedBox(width: 340, child: child);

const List<({String label, String value})> _purchase = [
  (label: 'Compra', value: 'TV'),
  (label: 'Cartão', value: 'Cartão Ipê'),
  (label: 'Parcela', value: r'R$ 120,00, na 4 de 10'),
  (label: 'Termina em', value: 'junho de 2027'),
];

/// O exemplo vivo: confirmar desliga os botões e troca a frase.
class _LiveProposal extends StatefulWidget {
  const new();

  @override
  State<_LiveProposal> createState() => _LiveProposalState();
}

class _LiveProposalState extends State<_LiveProposal> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) => CajuiProposalCard(
    title: _saved ? 'Guardado' : 'Entendi assim',
    rows: _purchase,
    confirmLabel: 'Guardar',
    onConfirm: _saved ? null : () => setState(() => _saved = true),
    cancelLabel: 'Corrigir',
    onCancel: _saved ? null : () {},
  );
}

/// O cartão de confirmação: o que a Juju entendeu, antes de guardar.
final ComponentDoc proposalCardDoc = ComponentDoc(
  name: 'Cartão de confirmação',
  api: 'CajuiProposalCard',
  summary:
      'O que a Juju entendeu, linha por linha, antes de guardar. Nada muda '
      'até a pessoa confirmar.',
  exampleWidth: 360,
  example: (_) => const _LiveProposal(),
  useWhen: const [
    'Na conversa, quando a frase vira cadastro: compra parcelada, dívida, cartão.',
    'Antes de apagar algo a pedido da pessoa.',
  ],
  avoidWhen: const [
    'Para o gasto simples do dia: a Juju lança na hora e oferece "Desfazer".',
    'Para escolher entre opções: use a fala com opções (CajuiChatPrompt).',
  ],
  variants: [
    (
      label: 'Apagar',
      api: 'isDestructive: true',
      builder: (_) => _sized(
        CajuiProposalCard(
          title: 'Vou apagar esta compra',
          rows: _purchase.take(2).toList(),
          confirmLabel: 'Apagar',
          onConfirm: () {},
          cancelLabel: 'Deixar como está',
          onCancel: () {},
          isDestructive: true,
        ),
      ),
    ),
  ],
  states: [
    (
      label: 'Já respondido',
      api: 'onConfirm: null, onCancel: null',
      builder: (_) => _sized(
        const CajuiProposalCard(
          title: 'Guardado',
          rows: _purchase,
          confirmLabel: 'Guardar',
          onConfirm: null,
          cancelLabel: 'Corrigir',
          onCancel: null,
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'A frase do alto.',
    ),
    (
      name: 'rows',
      type: 'List<({String label, String value})>',
      byDefault: null,
      meaning: 'O que foi entendido, já escrito.',
    ),
    (
      name: 'confirmLabel, cancelLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O texto dos dois botões.',
    ),
    (
      name: 'onConfirm, onCancel',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'As respostas. Nulos depois de respondido.',
    ),
    (
      name: 'isDestructive',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Confirmar apaga algo: o botão muda de cor.',
    ),
  ],
  code: '''
CajuiProposalCard(
  title: 'Entendi assim',
  rows: proposal.rows,
  confirmLabel: 'Guardar',
  onConfirm: proposal.isOpen ? viewModel.confirm : null,
  cancelLabel: 'Corrigir',
  onCancel: proposal.isOpen ? viewModel.correct : null,
)''',
  accessibility: const [
    'A frase do alto é anunciada quando o cartão aparece.',
    'Cada linha é lida inteira: "Cartão, Cartão Ipê".',
    'Um toque duplo não guarda duas vezes: os botões travam por um instante.',
    'Com a letra grande, os botões ficam um embaixo do outro.',
  ],
  rules: const [
    (
      good: 'O botão diz a ação: "Guardar", "Apagar".',
      bad: 'Dizer "OK" ou "Sim", que obriga a reler a frase.',
    ),
  ],
);
