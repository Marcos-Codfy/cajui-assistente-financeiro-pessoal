import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

const _row = CajuiListRow(
  title: 'Mercado',
  subtitle: 'Vale alimentação',
  trailing: CajuiAmountText(3840),
);

/// O exemplo vivo precisa de estado: a linha que sai pela esquerda some da
/// árvore, e quem usa decide o Desfazer, como o app faz.
class _SwipeDemo extends StatefulWidget {
  const new();

  @override
  State<_SwipeDemo> createState() => _SwipeDemoState();
}

class _SwipeDemoState extends State<_SwipeDemo> {
  // Cada volta da linha ganha um id novo: o Dismissible que saiu não pode
  // voltar com a mesma chave.
  int _round = 0;
  bool _gone = false;
  String _last = 'Deslize para a direita ou para a esquerda.';

  void _fix() => setState(() => _last = 'Abriria a correção do lançamento.');

  void _cancel() => setState(() {
    _gone = true;
    _last = 'Lançamento cancelado.';
  });

  void _undo() => setState(() {
    _gone = false;
    _round++;
    _last = 'Lançamento de volta.';
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: CajuiSpacing.md,
    children: [
      if (_gone)
        CajuiButton(
          label: 'Desfazer',
          variant: CajuiButtonVariant.secondary,
          onPressed: _undo,
        )
      else
        CajuiSwipeRow(
          id: 'mercado-$_round',
          startLabel: 'Corrigir',
          onStart: _fix,
          endLabel: 'Cancelar',
          onEnd: _cancel,
          child: _row,
        ),
      Text(_last),
    ],
  );
}

/// A linha deslizante: corrigir e cancelar um lançamento sem abrir outra
/// tela.
final ComponentDoc swipeRowDoc = ComponentDoc(
  name: 'Linha deslizante',
  api: 'CajuiSwipeRow',
  summary:
      'Uma linha que desliza: para a direita, corrigir, e a linha volta ao '
      'lugar; para a esquerda, cancelar, e a linha sai da lista. Quem usa '
      'decide o Desfazer.',
  exampleWidth: 380,
  example: (_) => const _SwipeDemo(),
  useWhen: const [
    'Para corrigir ou cancelar um lançamento direto na lista do mês.',
    'Quando a ação de sair pode ser desfeita logo depois, com um Desfazer.',
  ],
  avoidWhen: const [
    'Para a única forma de fazer uma ação: deslizar não se descobre olhando, então a ação também precisa estar na tela do lançamento.',
    'Para uma linha que só leva a outra tela: use a linha de lista (CajuiListRow) com seta.',
    'Para apagar algo que não volta: peça confirmação num aviso (CajuiNotice) antes.',
  ],
  variants: [
    (
      label: 'Lançamento no cartão de crédito',
      api: "endLabel: 'Cancelar'",
      builder: (_) => const CajuiSwipeRow(
        id: 'tenis',
        startLabel: 'Corrigir',
        onStart: _nothing,
        endLabel: 'Cancelar',
        onEnd: _nothing,
        child: CajuiListRow(
          title: 'Tênis',
          subtitle: 'Cartão Roxo · parcela 2 de 3',
          trailing: CajuiAmountText(13300),
        ),
      ),
    ),
  ],
  states: [
    (
      label: 'Em repouso: parece uma linha comum',
      api: 'CajuiSwipeRow(child: CajuiListRow(...))',
      builder: (_) => const CajuiSwipeRow(
        id: 'padaria',
        startLabel: 'Corrigir',
        onStart: _nothing,
        endLabel: 'Cancelar',
        onEnd: _nothing,
        child: CajuiListRow(
          title: 'Padaria',
          subtitle: 'Dinheiro',
          trailing: CajuiAmountText(1250),
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'id',
      type: 'String',
      byDefault: null,
      meaning:
          'O que identifica a linha na lista: ela some quando sai, e a '
          'chave não pode se repetir.',
    ),
    (
      name: 'child',
      type: 'Widget',
      byDefault: null,
      meaning: 'A linha, em geral uma CajuiListRow.',
    ),
    (
      name: 'startLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que deslizar para a direita faz: "Corrigir".',
    ),
    (
      name: 'onStart',
      type: 'VoidCallback',
      byDefault: null,
      meaning: 'Chamado ao deslizar para a direita; a linha volta ao lugar.',
    ),
    (
      name: 'endLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que deslizar para a esquerda faz: "Cancelar".',
    ),
    (
      name: 'onEnd',
      type: 'VoidCallback',
      byDefault: null,
      meaning:
          'Chamado quando a linha sai pela esquerda. Quem usa tira o item '
          'da lista e oferece o Desfazer.',
    ),
  ],
  code: '''
CajuiSwipeRow(
  id: entry.id,
  startLabel: 'Corrigir',
  onStart: () => openEdit(entry),
  endLabel: 'Cancelar',
  onEnd: () => cancelWithUndo(entry),
  child: EntryRow(entry),
)''',
  accessibility: const [
    'O leitor de tela não alcança o gesto de deslizar: a linha ganha "Corrigir" e "Cancelar" como ações próprias.',
    'Ao deslizar, o fundo mostra o ícone e o nome da ação, e não só a cor.',
    'Quem usa tira o item da lista em onEnd e oferece o Desfazer; sem isso, a linha que saiu volta a aparecer.',
    'Quem usa deixa as mesmas ações também na tela do lançamento, para quem não sabe que dá para deslizar.',
  ],
  rules: const [
    (
      good: 'Cancelar com Desfazer logo em seguida, por alguns segundos.',
      bad: 'Cancelar de vez, sem volta, num gesto que pode sair sem querer.',
    ),
    (
      good: 'Rótulos curtos com verbo: "Corrigir", "Cancelar".',
      bad: 'Rótulos como "Excluir para sempre!", com exclamação e susto.',
    ),
  ],
);
