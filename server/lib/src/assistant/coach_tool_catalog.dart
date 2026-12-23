import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/assistant/payment_choice.dart';

/// As ferramentas de acompanhamento da Juju: o saldo real, as consultas
/// calculadas, as metas e os combinados. As de lançamento ficam em
/// `AssistantToolCatalog`.
abstract final class CoachToolCatalog {
  /// Guarda o saldo do banco.
  static const informBalance = 'informar_saldo';

  /// Marca uma conta como paga.
  static const payBill = 'pagar_conta';

  /// O relatório de um período.
  static const report = 'relatorio';

  /// "Posso comprar?".
  static const canBuy = 'posso_comprar';

  /// Soma, média e diferença.
  static const calculate = 'calcular';

  /// Cria, muda ou encerra uma meta.
  static const defineGoal = 'definir_meta';

  /// Guarda dinheiro numa meta, ou tira.
  static const saveForGoal = 'guardar_na_meta';

  /// Anota um combinado ou uma lembrança.
  static const note = 'anotar';

  /// Encerra uma anotação.
  static const closeNote = 'encerrar_anotacao';

  /// As que só leem.
  static const Set<String> readOnly = {report, canBuy, calculate};

  static const _cents = {'type': 'integer', 'description': 'Em centavos.'};
  static const _text = {'type': 'string'};
  static const _date = {'type': 'string', 'description': 'AAAA-MM-DD.'};
  static const _month = {'type': 'string', 'description': 'AAAA-MM.'};

  /// As ferramentas, como vão para o modelo.
  static const List<ChatTool> tools = [
    ChatTool(
      name: informBalance,
      description:
          'Guarda quanto a pessoa disse que tem no banco agora: "tenho 2 mil '
          'na conta". Vale no lugar do saldo calculado.',
      parameters: {
        'type': 'object',
        'properties': {'valor_centavos': _cents},
        'required': ['valor_centavos'],
      },
    ),
    ChatTool(
      name: payBill,
      description:
          'Marca uma conta, parcela, fatura ou dízimo como pago: "paguei a '
          'luz". Lança o gasto e tira a conta da lista. Pegue o conta_id em '
          'contas_a_pagar.',
      parameters: {
        'type': 'object',
        'properties': {
          'conta_id': _text,
          'valor_centavos': {
            'type': 'integer',
            'description': 'Omita para o valor em aberto.',
          },
          'forma': {
            'type': 'string',
            'description':
                'Por onde foi pago: ${PaymentChoice.options}. Omita para pix.',
          },
          'data': _date,
          'lancamento_id': {
            'type': 'string',
            'description':
                'O "lancamento_parecido" da conta, quando a pessoa confirmou '
                'que é ele: liga sem lançar de novo.',
          },
          'repetido': {
            'type': 'boolean',
            'description': 'Só depois de a pessoa confirmar que é outro.',
          },
        },
        'required': ['conta_id'],
      },
    ),
    ChatTool(
      name: report,
      description:
          'O relatório de um período, comparado com o anterior: entrou, saiu, '
          'gasto por categoria e quanto mudou, média por dia e maiores '
          'gastos. Use para "como foi a semana", "comparado com o mês '
          'passado", "onde estou gastando mais". Para o mês, mande "mes"; sem '
          'argumentos, são só os últimos sete dias.',
      parameters: {
        'type': 'object',
        'properties': {'mes': _month, 'de': _date, 'ate': _date},
      },
    ),
    ChatTool(
      name: canBuy,
      description:
          'Confere se uma compra cabe, sem lançar nada: "posso comprar um '
          'tênis de 300?", "dá para parcelar em 10?".',
      parameters: {
        'type': 'object',
        'properties': {
          'valor_centavos': _cents,
          'parcelas': {
            'type': 'integer',
            'description': 'Quando parcelado no cartão.',
          },
        },
        'required': ['valor_centavos'],
      },
    ),
    ChatTool(
      name: calculate,
      description:
          'Soma, média ou diferença de valores que já apareceram no resumo ou '
          'nas ferramentas. Use sempre que precisar de uma conta. Nunca junte '
          'vale com dinheiro.',
      parameters: {
        'type': 'object',
        'properties': {
          'conta': {
            'type': 'string',
            'enum': ['soma', 'media', 'diferenca'],
          },
          'valores_centavos': {
            'type': 'array',
            'items': {'type': 'integer'},
          },
        },
        'required': ['conta', 'valores_centavos'],
      },
    ),
    ChatTool(
      name: defineGoal,
      description:
          'Cria uma meta de guardar dinheiro, ou muda e encerra a de '
          'meta_id. Só quando a pessoa quiser.',
      parameters: {
        'type': 'object',
        'properties': {
          'meta_id': _text,
          'nome': _text,
          'valor_centavos': _cents,
          'ate_mes': _month,
          'encerrar': {'type': 'boolean'},
        },
      },
    ),
    ChatTool(
      name: saveForGoal,
      description:
          'Registra dinheiro que a pessoa guardou numa meta: "guardei 100 '
          'para a viagem". Com tirar=true, o que ela pegou de volta.',
      parameters: {
        'type': 'object',
        'properties': {
          'meta_id': _text,
          'valor_centavos': _cents,
          'tirar': {'type': 'boolean'},
        },
        'required': ['meta_id', 'valor_centavos'],
      },
    ),
    ChatTool(
      name: note,
      description:
          'Anota um combinado que a pessoa aceitou ("segurar o delivery até '
          'domingo") ou algo que ela pediu para lembrar ("recebo por '
          'quinzena"). Uma frase de até 80 letras, sem nome de gente.',
      parameters: {
        'type': 'object',
        'properties': {
          'tipo': {
            'type': 'string',
            'enum': ['combinado', 'lembranca'],
          },
          'texto': _text,
          'conferir_em': {
            'type': 'string',
            'description':
                'AAAA-MM-DD, só no combinado. Omita para daqui a uma semana.',
          },
        },
        'required': ['tipo', 'texto'],
      },
    ),
    ChatTool(
      name: closeNote,
      description:
          'Encerra um combinado, dizendo se foi cumprido, ou apaga uma '
          'lembrança que não vale mais.',
      parameters: {
        'type': 'object',
        'properties': {
          'id': _text,
          'cumprido': {'type': 'boolean'},
        },
        'required': ['id'],
      },
    ),
  ];
}
