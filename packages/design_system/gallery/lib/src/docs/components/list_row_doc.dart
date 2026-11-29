import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// A linha de lista: o lançamento, a parcela, o item de configuração.
final ComponentDoc listRowDoc = ComponentDoc(
  name: 'Linha de lista',
  api: 'CajuiListRow',
  summary:
      'Uma linha de lista. O título é o que foi comprado; o subtítulo, por '
      'onde foi pago. Assim o cartão de crédito aparece como forma de '
      'pagamento, e nunca como gasto.',
  exampleWidth: 380,
  example: (_) => const CajuiListRow(
    title: 'Mercado',
    subtitle: 'Vale alimentação',
    leading: CajuiIcon(CajuiIconData.receipt),
    trailing: CajuiAmountText(3840),
    onPressed: _nothing,
    semanticLabel: r'Mercado, vale alimentação, R$ 38,40',
  ),
  useWhen: const [
    'Para cada lançamento de uma lista: o que foi, por onde foi pago e o valor.',
    'Para um item de configuração, com o interruptor ou a seta à direita.',
    'Para ir a outra tela a partir de uma lista, com a seta e onPressed.',
  ],
  avoidWhen: const [
    'Para corrigir ou cancelar deslizando: envolva a linha na linha deslizante (CajuiSwipeRow).',
    'Para as portas mais usadas do Início: use o ladrilho (CajuiTile).',
    'Para um número com frase de apoio: use o cartão de número (CajuiStatCard).',
  ],
  variants: [
    (
      label: 'Só o título',
      api: "CajuiListRow(title: 'Farmácia')",
      builder: (_) => const CajuiListRow(title: 'Farmácia'),
    ),
    (
      label: 'Pago no cartão de crédito',
      api: "subtitle: 'Cartão Roxo · 2 de 3'",
      builder: (_) => const CajuiListRow(
        title: 'Tênis',
        subtitle: 'Cartão Roxo · parcela 2 de 3',
        leading: CajuiIcon(CajuiIconData.card),
        trailing: CajuiAmountText(13300),
      ),
    ),
    (
      label: 'Com seta, levando a outra tela',
      api: 'trailing: CajuiIcon(CajuiIconData.chevronRight)',
      builder: (_) => const CajuiListRow(
        title: 'Minhas contas',
        subtitle: 'Renda e contas fixas',
        trailing: CajuiIcon(CajuiIconData.chevronRight),
        onPressed: _nothing,
        semanticLabel: 'Minhas contas, renda e contas fixas',
      ),
    ),
  ],
  states: [
    (
      label: 'Estática',
      api: 'onPressed: null',
      builder: (_) => const CajuiListRow(
        title: 'Aluguel',
        subtitle: 'Pix',
        trailing: CajuiAmountText(120000),
      ),
    ),
    (
      label: 'Tocável',
      api: 'onPressed: abrir, semanticLabel: ...',
      builder: (_) => const CajuiListRow(
        title: 'Padaria',
        subtitle: 'Dinheiro',
        trailing: CajuiAmountText(1250),
        onPressed: _nothing,
        semanticLabel: r'Padaria, dinheiro, R$ 12,50',
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O que foi: "Mercado".',
    ),
    (
      name: 'subtitle',
      type: 'String?',
      byDefault: null,
      meaning: 'Por onde foi pago, ou outro apoio: "Vale alimentação".',
    ),
    (
      name: 'leading',
      type: 'Widget?',
      byDefault: null,
      meaning:
          'O que vem antes, numa caixa de 40: ícone ou emoji da categoria.',
    ),
    (
      name: 'trailing',
      type: 'Widget?',
      byDefault: null,
      meaning: 'O que vem depois: valor, interruptor ou seta.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Torna a linha tocável. Nulo deixa a linha estática.',
    ),
    (
      name: 'semanticLabel',
      type: 'String?',
      byDefault: null,
      meaning:
          'O nome completo da linha para o leitor de tela. Obrigatório '
          'quando há onPressed.',
    ),
  ],
  code: r'''
CajuiListRow(
  title: entry.what,
  subtitle: entry.paidWith,
  leading: CategoryIcon(entry.category),
  trailing: CajuiAmountText(entry.cents),
  onPressed: () => openEntry(entry),
  semanticLabel: 'Mercado, vale alimentação, R$ 38,40',
)''',
  accessibility: const [
    'Tocável, a linha vira um controle só, com o nome de semanticLabel.',
    'Um assert reprova linha tocável sem semanticLabel ainda no desenvolvimento.',
    'Quem usa escreve o semanticLabel com tudo o que a linha mostra: o que foi, por onde foi pago e o valor.',
    'Ícone no leading sem semanticLabel próprio é decorativo e fica escondido do leitor de tela.',
  ],
  rules: const [
    (
      good: 'Título com o que foi comprado e subtítulo com o cartão: "Tênis · Cartão Roxo".',
      bad: 'Título "Cartão Roxo": o cartão é forma de pagamento, não o gasto.',
    ),
    (
      good: 'Subtítulo "Vale alimentação" quando a compra saiu do vale.',
      bad:
          'Misturar compra do vale e compra em dinheiro num total de lista só.',
    ),
  ],
);
