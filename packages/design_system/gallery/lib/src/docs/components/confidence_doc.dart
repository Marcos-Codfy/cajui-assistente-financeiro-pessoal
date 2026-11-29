import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

DocSpecimen _level(String label, CajuiConfidenceLevel level) => (
  label: label,
  api: 'CajuiConfidenceLevel.${level.name}',
  builder: (_) => CajuiConfidenceIndicator(level),
);

/// O indicador de confiança: com que certeza o app preencheu um campo.
final ComponentDoc confidenceDoc = ComponentDoc(
  name: 'Indicador de confiança',
  api: 'CajuiConfidenceIndicator',
  summary:
      'Três pontos e uma frase que dizem com que certeza um campo foi '
      'preenchido a partir de um comprovante ou de uma frase falada. A '
      'pessoa sabe o que conferir antes de lançar.',
  example: (_) => const CajuiConfidenceIndicator(CajuiConfidenceLevel.high),
  useWhen: const [
    'Ao lado de um campo que o app propôs sozinho: a categoria, a forma de pagamento, o valor lido do comprovante.',
    'Para dizer se a forma de pagamento lida foi cartão de crédito, dinheiro ou vale, e se vale conferir.',
  ],
  avoidWhen: const [
    'Para um campo que a pessoa mesma preencheu: ali não há palpite a medir.',
    'Para um erro de leitura: use o aviso (CajuiNotice) com a frase do catálogo de erros.',
    'Para mostrar porcentagem de certeza: a pessoa precisa saber o que fazer, e não um número.',
  ],
  variants: [
    _level('Alta: campo preenchido', CajuiConfidenceLevel.high),
    _level('Média: dois ou três candidatos', CajuiConfidenceLevel.medium),
    _level('Baixa: campo vazio, sem palpite', CajuiConfidenceLevel.low),
  ],
  props: const [
    (
      name: 'level',
      type: 'CajuiConfidenceLevel',
      byDefault: null,
      meaning:
          'A zona de confiança: high (3 pontos, "Confiança alta"), medium '
          '(2, "Fiquei entre estas") ou low (1, "Não consegui identificar").',
    ),
  ],
  code: '''
Row(
  children: [
    CategoryChip(proposal.category),
    CajuiConfidenceIndicator(proposal.level),
  ],
)''',
  accessibility: const [
    'A confiança nunca é dita só por cor nem só pelos pontos: a frase está sempre lá.',
    'O leitor de tela anuncia a frase; os pontos são decorativos e ficam escondidos dele.',
    'Ponto cheio e ponto vazio diferem pela forma, e não pela cor.',
    'Quem usa põe o indicador junto do campo a que ele se refere, para a frase não ficar solta.',
  ],
  rules: const [
    (
      good: 'Mostrar "Fiquei entre estas" com os candidatos, sem escolher por ela.',
      bad: 'Pré-selecionar um candidato com confiança média, como se fosse certeza.',
    ),
    (
      good: 'Com confiança baixa na forma de pagamento, deixar o campo vazio para a pessoa dizer se foi cartão ou vale.',
      bad: 'Chutar dinheiro quando o comprovante era do vale alimentação.',
    ),
  ],
);
