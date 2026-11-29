import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

const _cards = CajuiTile(
  icon: CajuiIconData.card,
  title: 'Cartões',
  subtitle: 'Faturas e limites de cada cartão',
  onPressed: _nothing,
);

const _voucher = CajuiTile(
  icon: CajuiIconData.voucher,
  title: 'Vale',
  subtitle: 'O que ainda cabe no vale alimentação',
  onPressed: _nothing,
);

const _debts = CajuiTile(
  icon: CajuiIconData.debt,
  title: 'Dívidas',
  subtitle: 'Parcelas e quanto falta pagar',
  onPressed: _nothing,
);

const _month = CajuiTile(
  icon: CajuiIconData.calendar,
  title: 'Meu mês',
  subtitle: 'Renda, gastos e o que sobra',
  onPressed: _nothing,
);

/// O ladrilho: a porta de destaque do Início, arrumada em grade.
final ComponentDoc tileDoc = ComponentDoc(
  name: 'Ladrilho',
  api: 'CajuiTile',
  summary:
      'Uma porta de destaque: ícone, nome e uma frase do que tem lá '
      'dentro. CajuiTileGrid arruma os ladrilhos de dois em dois, cada par '
      'da mesma altura.',
  exampleWidth: 400,
  example: (_) =>
      const CajuiTileGrid(children: [_cards, _voucher, _debts, _month]),
  useWhen: const [
    'Para as quatro portas mais usadas do Início, que cabem numa olhada.',
    'Sempre dentro de CajuiTileGrid, para os pares terem a mesma altura.',
  ],
  avoidWhen: const [
    'Para uma lista longa de destinos: use a linha de lista com seta (CajuiListRow).',
    'Para mostrar um valor: use o cartão de número (CajuiStatCard).',
    'Para as portas de menos uso: guarde-as no "Mais" (CajuiDisclosure).',
  ],
  variants: [
    (label: 'Sozinho', api: 'CajuiTile(...)', builder: (_) => _cards),
    (
      label: 'Grade com número ímpar',
      api: 'CajuiTileGrid(children: [a, b, c])',
      builder: (_) => const CajuiTileGrid(children: [_cards, _voucher, _debts]),
    ),
  ],
  states: [
    (
      label: 'Frase longa: corta na segunda linha',
      api: 'subtitle com mais de duas linhas',
      builder: (_) => const CajuiTileGrid(
        children: [
          CajuiTile(
            icon: CajuiIconData.receipt,
            title: 'Lançamentos',
            subtitle:
                'Tudo o que você lançou no mês, com a forma de pagamento '
                'de cada compra e o que ainda vai cair na fatura',
            onPressed: _nothing,
          ),
          _voucher,
        ],
      ),
    ),
  ],
  props: const [
    (
      name: 'icon',
      type: 'CajuiIconData',
      byDefault: null,
      meaning: 'O ícone da porta, decorativo: o nome já diz tudo.',
    ),
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O nome: "Cartões". Também é o nome lido pelo leitor de tela.',
    ),
    (
      name: 'subtitle',
      type: 'String',
      byDefault: null,
      meaning: 'O que tem lá dentro, em até duas linhas.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback',
      byDefault: null,
      meaning: 'Abre a porta. Obrigatório: ladrilho sempre leva a algum lugar.',
    ),
    (
      name: 'children',
      type: 'List<Widget>',
      byDefault: null,
      meaning: 'Só em CajuiTileGrid: as portas, de dois em dois.',
    ),
  ],
  code: '''
CajuiTileGrid(
  children: [
    CajuiTile(
      icon: CajuiIconData.card,
      title: 'Cartões',
      subtitle: 'Faturas e limites de cada cartão',
      onPressed: () => open(Routes.cards),
    ),
    // as outras três portas
  ],
)''',
  accessibility: const [
    'O ladrilho inteiro é um controle só, com o título como nome.',
    'O ícone é decorativo e fica escondido do leitor de tela.',
    'Quem usa escreve um título que se entende sozinho, porque o leitor de tela não lê a frase de apoio como nome.',
  ],
  rules: const [
    (
      good: 'Quatro portas, as mais usadas, em grade de duas colunas.',
      bad: 'Oito ladrilhos empilhados que pedem rolagem: vira uma lista mal feita.',
    ),
    (
      good: 'Frase curta que diz o que tem dentro: "Faturas e limites de cada cartão".',
      bad: 'Chamar o cartão de crédito de gasto na frase: ele é forma de pagamento.',
    ),
  ],
);
