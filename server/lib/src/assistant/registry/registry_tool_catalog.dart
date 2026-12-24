import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/assistant/payment_choice.dart';

/// As ferramentas do cadastro: cartões, parcelas, dívidas e contas fixas.
///
/// Todas, menos o desfazer, só preparam a mudança e esperam o sim da pessoa
/// (RN-1170).
abstract final class RegistryToolCatalog {
  /// Cadastra um cartão.
  static const registerCard = 'cadastrar_cartao';

  /// Corrige um cartão.
  static const correctCard = 'corrigir_cartao';

  /// Cadastra a parcela de uma compra anterior ao app.
  static const registerInstallment = 'cadastrar_parcela';

  /// Corrige uma parcela.
  static const correctInstallment = 'corrigir_parcela';

  /// Cadastra uma dívida.
  static const registerDebt = 'cadastrar_divida';

  /// Corrige uma dívida.
  static const correctDebt = 'corrigir_divida';

  /// Cadastra uma conta fixa ou assinatura.
  static const registerBill = 'cadastrar_conta_fixa';

  /// Corrige uma conta fixa.
  static const correctBill = 'corrigir_conta_fixa';

  /// Apaga um item do cadastro.
  static const remove = 'apagar_cadastro';

  /// Desfaz a última mudança de um item.
  static const undo = 'desfazer_cadastro';

  static const _text = {'type': 'string'};
  static const _cents = {'type': 'integer', 'description': 'Em centavos.'};
  static const _count = {'type': 'integer'};
  static const _day = {'type': 'integer', 'description': 'Dia do mês, 1 a 31.'};
  static const Map<String, Object?> _item = {
    'type': 'string',
    'enum': ['cartao', 'parcela', 'divida', 'conta_fixa'],
  };

  static const Map<String, Object?> _card = {
    'nome': _text,
    'dia_fechamento': _day,
    'dia_vencimento': _day,
    'limite_centavos': _cents,
    'cor': {
      'type': 'string',
      'description': 'Só se a pessoa pediu: a cor ou o nome do banco.',
    },
  };

  static const Map<String, Object?> _installment = {
    'cartao_id': {'type': 'string', 'description': 'Um id de "cartoes".'},
    'descricao': {'type': 'string', 'description': 'O que foi comprado.'},
    'valor_parcela_centavos': _cents,
    'total_parcelas': _count,
    'proxima_parcela': {
      'type': 'integer',
      'description': 'O número da parcela que vem na próxima fatura.',
    },
    'parcelas_pagas': {
      'type': 'integer',
      'description': 'No lugar de proxima_parcela, se ela disse quantas pagou.',
    },
  };

  static const Map<String, Object?> _debt = {
    'credor': {'type': 'string', 'description': 'A quem se deve.'},
    'tipo': {
      'type': 'string',
      'enum': [
        'emprestimo', 'financiamento', 'pessoa', 'conta_atrasada', //
        'rotativo',
      ],
    },
    'valor_parcela_centavos': _cents,
    'total_parcelas': _count,
    'parcelas_pagas': _count,
    'dia_vencimento': _day,
    'saldo_centavos': {
      'type': 'integer',
      'description':
          'Só para dívida sem número de parcelas: quanto se deve hoje.',
    },
    'observacao': _text,
  };

  static const Map<String, Object?> _bill = {
    'nome': _text,
    'valor_centavos': _cents,
    'dia_vencimento': _day,
    'categoria_id': {
      'type': 'string',
      'description': 'O id de uma categoria do cadastro.',
    },
    'grupo': {
      'type': 'string',
      'enum': ['conta_fixa', 'assinatura'],
    },
    'forma': {
      'type': 'string',
      'description': '${PaymentChoice.options}, ou o id de um cartão.',
    },
  };

  /// As ferramentas, como vão para o modelo.
  static const List<ChatTool> tools = [
    ChatTool(
      name: registerCard,
      description:
          'Prepara o cadastro de um cartão de crédito. Falta o dia em que '
          'fecha ou vence? Pergunte.',
      parameters: {
        'type': 'object',
        'properties': _card,
        'required': ['nome', 'dia_fechamento', 'dia_vencimento'],
      },
    ),
    ChatTool(
      name: correctCard,
      description:
          'Prepara a correção de um cartão: nome, dias, limite ou cor. Mande '
          'só o que muda.',
      parameters: {
        'type': 'object',
        'properties': {'cartao_id': _text, ..._card},
        'required': ['cartao_id'],
      },
    ),
    ChatTool(
      name: registerInstallment,
      description:
          'Prepara a parcela de uma compra no cartão que começou ANTES do '
          'app: "comprei uma TV em 10 vezes e já paguei 3". Compra de agora é '
          'lancar_despesa com "parcelas". Se ela disse o valor total da '
          'compra, divida com calcular.',
      parameters: {
        'type': 'object',
        'properties': _installment,
        'required': [
          'cartao_id', 'descricao', 'valor_parcela_centavos', //
          'total_parcelas',
        ],
      },
    ),
    ChatTool(
      name: correctInstallment,
      description:
          'Prepara a correção de uma parcela de "cartoes". Mande só o que '
          'muda.',
      parameters: {
        'type': 'object',
        'properties': {'parcela_id': _text, ..._installment},
        'required': ['parcela_id'],
      },
    ),
    ChatTool(
      name: registerDebt,
      description:
          'Prepara o cadastro de uma dívida fora do cartão. Parcelada: valor '
          'da parcela, total, pagas e dia. Sem parcelas certas: '
          'saldo_centavos.',
      parameters: {
        'type': 'object',
        'properties': _debt,
        'required': ['credor'],
      },
    ),
    ChatTool(
      name: correctDebt,
      description:
          'Prepara a correção de uma dívida de "dividas". Mande só o que '
          'muda. Pagamento não é correção: use pagar_conta ou abater_divida.',
      parameters: {
        'type': 'object',
        'properties': {
          'divida_id': _text,
          ..._debt,
          'valor_para_quitar_centavos': {
            'type': 'integer',
            'description': 'Quanto o credor pede para quitar tudo hoje.',
          },
        },
        'required': ['divida_id'],
      },
    ),
    ChatTool(
      name: registerBill,
      description:
          'Prepara o cadastro de uma conta que se repete todo mês: aluguel, '
          'internet, assinatura. Conta de um mês só é lancar_despesa.',
      parameters: {
        'type': 'object',
        'properties': _bill,
        'required': [
          'nome', 'valor_centavos', 'dia_vencimento', 'categoria_id', //
        ],
      },
    ),
    ChatTool(
      name: correctBill,
      description:
          'Prepara a correção de uma conta de "contas_fixas": valor, dia ou '
          'nome. Mande só o que muda.',
      parameters: {
        'type': 'object',
        'properties': {'conta_fixa_id': _text, ..._bill},
        'required': ['conta_fixa_id'],
      },
    ),
    ChatTool(
      name: remove,
      description:
          'Prepara a remoção de um cartão, parcela ou dívida, ou o '
          'encerramento de uma conta fixa. Lançamento se cancela com '
          'cancelar_lancamento.',
      parameters: {
        'type': 'object',
        'properties': {'tipo': _item, 'id': _text},
        'required': ['tipo', 'id'],
      },
    ),
    ChatTool(
      name: undo,
      description:
          'Desfaz a última mudança de um cartão, parcela, dívida ou conta '
          'fixa: devolve o que foi apagado ou volta à versão de antes. Grava '
          'na hora.',
      parameters: {
        'type': 'object',
        'properties': {'tipo': _item, 'id': _text},
        'required': ['tipo', 'id'],
      },
    ),
  ];
}
