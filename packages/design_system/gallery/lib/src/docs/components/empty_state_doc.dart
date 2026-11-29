import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

/// O vazio centraliza o texto pela largura que recebe; sem uma largura de
/// celular, a frase se esticaria pela página inteira.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

DocSpecimen _art(String label, CajuiCerrado kind, String title) => (
  label: label,
  api: 'CajuiCerradoArt(CajuiCerrado.${kind.name})',
  builder: (_) => _sized(
    CajuiEmptyState(
      title: title,
      message: 'Quando houver, aparece aqui.',
      illustration: CajuiCerradoArt(kind, size: 96),
    ),
  ),
);

/// O estado vazio: a área antes de existir qualquer dado.
final ComponentDoc emptyStateDoc = ComponentDoc(
  name: 'Estado vazio',
  api: 'CajuiEmptyState',
  summary:
      'A tela antes do primeiro dado. Convida em vez de constatar: uma '
      'ilustração leve, uma frase na voz da marca e o próximo passo.',
  exampleWidth: 360,
  example: (_) => const CajuiEmptyState(
    title: 'Nada lançado ainda.',
    message: 'Compartilhe um comprovante de qualquer app, ou lance o primeiro à mão.',
    illustration: CajuiCerradoArt(CajuiCerrado.cashew),
    action: CajuiNoticeAction(label: 'Lançar o primeiro', onPressed: _nothing),
  ),
  useWhen: const [
    'Na primeira vez que a pessoa abre uma área: lançamentos, contas fixas, cartões.',
    'Quando um filtro não encontra nada, só com texto e sem ilustração.',
  ],
  avoidWhen: const [
    'Enquanto os dados ainda estão chegando: use o esqueleto (CajuiSkeleton).',
    'Quando algo deu errado ao carregar: use o aviso (CajuiNotice), com a saída.',
  ],
  variants: [
    _art('Cajuí', CajuiCerrado.cashew, 'Nada lançado ainda.'),
    _art('Folha', CajuiCerrado.leaf, 'Nenhuma meta guardada.'),
    _art('Ipê', CajuiCerrado.ipe, 'Nenhuma dívida em aberto.'),
    (
      label: 'Herói, o primeiro vazio do app',
      api: 'CajuiHeroFruit()',
      builder: (_) => _sized(
        const CajuiEmptyState(
          title: 'Comece pelo salário.',
          message: 'Com ele, o Cajui mostra quanto sobra no mês.',
          illustration: CajuiHeroFruit(size: 120),
        ),
      ),
    ),
  ],
  states: [
    (
      label: 'Só texto, vindo de um filtro',
      api: 'illustration: null',
      builder: (_) => _sized(
        const CajuiEmptyState(
          title: 'Nada em mercado neste mês.',
          message: 'Troque o mês ou a categoria para ver outros gastos.',
        ),
      ),
    ),
    (
      label: 'Com o próximo passo',
      api: 'action',
      builder: (_) => _sized(
        const CajuiEmptyState(
          title: 'Nenhuma conta fixa.',
          message:
              'Aluguel, internet e luz entram aqui uma vez e valem todo mês.',
          action: CajuiNoticeAction(
            label: 'Cadastrar conta',
            onPressed: _nothing,
          ),
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'A frase principal, no tom da marca: "Nada lançado ainda."',
    ),
    (
      name: 'message',
      type: 'String',
      byDefault: null,
      meaning: 'O convite: o que fazer para a área ganhar dados.',
    ),
    (
      name: 'illustration',
      type: 'Widget?',
      byDefault: null,
      meaning:
          'Um CajuiCerradoArt nos vazios de lista ou o CajuiHeroFruit no '
          'primeiro vazio do app. Sem ela, só texto.',
    ),
    (
      name: 'action',
      type: 'CajuiNoticeAction?',
      byDefault: null,
      meaning: 'O próximo passo, num botão principal abaixo do texto.',
    ),
  ],
  code: '''
CajuiEmptyState(
  title: 'Nada lançado ainda.',
  message: 'Compartilhe um comprovante de qualquer app, '
      'ou lance o primeiro à mão.',
  illustration: const CajuiCerradoArt(CajuiCerrado.cashew),
  action: CajuiNoticeAction(
    label: 'Lançar o primeiro',
    onPressed: entry.open,
  ),
)''',
  accessibility: const [
    'Título e mensagem são texto comum, lidos na ordem pelo leitor de tela.',
    'As ilustrações são decorativas por padrão: só ganham nome com semanticLabel.',
    'A ilustração balança só no nível de movimento completo; nos outros fica parada.',
    'Quem usa precisa escrever um título que faça sentido sozinho, sem depender do desenho.',
  ],
  rules: const [
    (
      good: 'Convide: "Nada lançado ainda." e diga como começar.',
      bad: 'Constatar: "Nenhum dado encontrado."',
    ),
    (
      good: 'No máximo um herói (CajuiHeroFruit) por tela; nas listas, a ilustração leve.',
      bad: 'Repetir o mesmo desenho em todos os vazios, ou o herói em toda lista.',
    ),
  ],
);
