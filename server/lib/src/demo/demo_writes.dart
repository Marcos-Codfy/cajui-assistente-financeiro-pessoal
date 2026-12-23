import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/assistant/coach_tool_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/demo_turn.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/nlp/date_reader.dart';
import 'package:server/src/demo/nlp/demo_slots.dart';

/// Os pedidos que gravam algo novo: gasto, entrada e abatimento de dívida.
///
/// Cada um é feito em duas voltas, como o modelo faz: primeiro pede a
/// ferramenta; na volta seguinte, com o resultado dela, redige a resposta.
/// Quem confere e grava é a ferramenta do servidor, com as regras de sempre.
abstract final class DemoWrites {
  /// "gastei 12 na padaria", "paguei 300 no cartão Ipê em 3x".
  static ChatReply expense(DemoTurn turn) {
    final done = turn.results[AssistantToolCatalog.recordExpense];
    if (done != null) return turn.say(_recorded(turn, done));
    final text = turn.question;
    final slots = _slots(turn, DemoIntent.expense);
    final category = slots.category;
    return turn.call(AssistantToolCatalog.recordExpense, {
      'descricao': category == null
          ? 'Compra'
          : DemoText.spoken(text, category.word),
      'valor_centavos': slots.amount,
      'categoria_id': category?.id ?? turn.catalog.fallbackCategory,
      'forma': ?slots.payment,
      'data': ?slots.isoDate,
      'parcelas': ?slots.installments,
      if (DemoText.plain(text).contains('outro')) 'repetido': true,
    });
  }

  static String _recorded(DemoTurn turn, Map<String, Object?> result) {
    final refused = result['erro'];
    if (refused != null) {
      return 'Não lancei: $refused. Se for mesmo outro gasto, repita a frase '
          'com "é outro".';
    }
    final parts = DemoText.installments(turn.question);
    // "Lancei Padaria: R$ 12,00 em Padaria" repetia a palavra.
    final category = result['categoria'] == result['descricao']
        ? ''
        : ' em ${result['categoria']}';
    return 'Lancei ${result['descricao']}: '
        '${DemoText.money(result['valor_centavos'])}$category, '
        'pago com ${result['forma']}'
        '${parts == null ? '' : ', em $parts parcelas'}, '
        'no dia ${DemoText.shortDate(result['data'])}.';
  }

  /// "paguei Aluguel": o valor e a categoria saem da conta do mês, como a
  /// descrição da ferramenta de contas ensina ao modelo.
  static ChatReply payBill(DemoTurn turn) {
    final done = turn.results[CoachToolCatalog.payBill];
    if (done != null) return turn.say(_paid(done));
    final due = turn.results[AssistantToolCatalog.dueBills];
    if (due == null) return turn.call(AssistantToolCatalog.dueBills, const {});
    final bills = [
      for (final bill in due['contas'] as List? ?? const [])
        if (bill is Map) bill,
    ];
    final bill = bills
        .where((bill) => DemoText.shares(turn.question, '${bill['conta']}'))
        .firstOrNull;
    if (bill == null) return turn.say(_whichBill(bills));
    return turn.call(CoachToolCatalog.payBill, {
      'conta_id': bill['conta_id'],
      'forma': ?turn.catalog.paymentIn(turn.question),
      'data': ?_date(turn),
    });
  }

  static String _paid(Map<String, Object?> done) => done['erro'] == null
      ? '${done['conta_paga']} está paga: ${done['pago']} saíram do seu saldo. '
            'Ainda falta pagar ${done['falta_pagar']}.'
      : 'Não marquei como paga: ${done['erro']}.';

  static String _whichBill(List<Map<Object?, Object?>> bills) => bills.isEmpty
      ? 'Não há conta pendente neste mês. Para lançar um gasto, diga o valor: '
            '"gastei 12 na padaria".'
      : 'Qual conta? Pendentes: '
            '${bills.map((bill) => bill['conta']).join(', ')}.';

  /// "recebi 3200 de salário", "caiu o vale".
  static ChatReply income(DemoTurn turn) {
    final done = turn.results[AssistantToolCatalog.recordIncome];
    if (done != null) {
      return turn.say(
        done['erro'] != null
            ? 'Não registrei: ${done['erro']}.'
            : 'Registrei a entrada de ${DemoText.money(done['valor_centavos'])}'
                  ' (${done['o_que']}).',
      );
    }
    final words = DemoText.plain(turn.question);
    return turn.call(AssistantToolCatalog.recordIncome, {
      'valor_centavos': AmountExtractor.first(turn.question),
      'moeda': words.contains('vale') ? 'vale' : 'dinheiro',
      'tipo': words.contains('salario') ? 'salario' : 'avulsa',
      'salario_id': ?turn.catalog.salaryIn(turn.question),
      'data': ?_date(turn),
    });
  }

  /// "abati 200 do empréstimo".
  static ChatReply debt(DemoTurn turn) {
    final done = turn.results[AssistantToolCatalog.payDownDebt];
    if (done != null) return turn.say(_paidDown(done));
    final debt = turn.catalog.debtIn(turn.question);
    if (debt == null) {
      final names = turn.catalog.creditors;
      return turn.say(
        names.isEmpty
            ? 'Não há dívida cadastrada para abater.'
            : 'De qual dívida? Tenho: ${names.join(', ')}.',
      );
    }
    return turn.call(AssistantToolCatalog.payDownDebt, {
      'divida_id': debt.id,
      'valor_centavos': AmountExtractor.first(turn.question),
      'forma': ?turn.catalog.paymentIn(turn.question),
      'data': ?_date(turn),
    });
  }

  static String _paidDown(Map<String, Object?> result) {
    if (result['erro'] != null) return 'Não abati: ${result['erro']}.';
    return 'Abati ${DemoText.money(result['valor_centavos'])} de '
        '${result['divida']}. Ainda faltam '
        '${DemoText.money(result['ainda_deve_centavos'])}.';
  }

  static String? _date(DemoTurn turn) {
    final date = DateReader.read(turn.question, turn.today);
    return date == null ? null : DemoText.iso(date);
  }

  static DemoSlots _slots(DemoTurn turn, DemoIntent intent) =>
      DemoSlots.read(turn.question, intent, turn.catalog, turn.today);
}
