import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/demo_turn.dart';
import 'package:server/src/demo/nlp/help_retriever.dart';

/// As respostas que só leem: lançamentos, contas a pagar, números do mês e
/// ajuda.
///
/// Cada valor dito sai pronto do resumo ou de uma ferramenta, sem conta
/// feita aqui: é a mesma exigência que o servidor faz ao modelo (RN-943), e
/// ele confere a resposta antes de ela sair.
abstract final class DemoAnswers {
  static const _shown = 6;

  /// "o que gastei este mês?"
  static ChatReply list(DemoTurn turn) {
    final listed = turn.results[AssistantToolCatalog.listEntries];
    if (listed == null) {
      return turn.call(AssistantToolCatalog.listEntries, const {});
    }
    final entries = [
      for (final entry in listed['lancamentos'] as List? ?? const [])
        if (entry is Map) entry,
    ];
    if (entries.isEmpty) return turn.say('Nenhum lançamento neste mês ainda.');
    final lines = entries.take(_shown).map(_entryLine);
    return turn.say(
      'Os mais recentes de ${listed['total_lancamentos']} lançamentos:\n'
      '${lines.join('\n')}\n'
      'No mês: ${DemoText.money(listed['gasto_centavos_dinheiro'])} em '
      'dinheiro e ${DemoText.money(listed['gasto_centavos_vale'])} no vale.',
    );
  }

  /// "o que falta pagar?"
  static ChatReply dueBills(DemoTurn turn) {
    final due = turn.results[AssistantToolCatalog.dueBills];
    if (due == null) return turn.call(AssistantToolCatalog.dueBills, const {});
    final bills = [
      for (final bill in due['contas'] as List? ?? const [])
        if (bill is Map) bill,
    ];
    if (bills.isEmpty) return turn.say('Nenhuma conta pendente neste mês.');
    return turn.say('Ainda faltam pagar:\n${bills.map(_billLine).join('\n')}');
  }

  static String _entryLine(Map<Object?, Object?> entry) =>
      '• ${DemoText.shortDate(entry['data'])} ${entry['descricao']}: '
      '${DemoText.money(entry['valor_centavos'])} (${entry['categoria']})';

  static String _billLine(Map<Object?, Object?> bill) =>
      '• ${bill['conta']}: ${DemoText.money(bill['valor_centavos'])}, '
      '${_due(bill)}';

  static String _due(Map<Object?, Object?> bill) => bill['vence'] == null
      ? 'sem dia marcado'
      : '${bill['vencida'] == true ? 'venceu' : 'vence'} em '
            '${DemoText.shortDate(bill['vence'])}';

  /// O assunto de cada pergunta e os números do resumo que a respondem.
  static const _topics = <String, List<String>>{
    'sobr|fechar|falta|saldo|tenho': [
      'Meu saldo agora',
      'Falta pagar',
      'Saldo depois de pagar tudo',
      'Faltam para pagar tudo',
    ],
    'renda|salario|ganho': ['Entrou na conta', 'Salário que ainda'],
    'fixas|aluguel|assinatura': ['Falta pagar'],
    'vale': ['Vale do mês', 'O que entrou de fato, no vale'],
    'divida|parcela': ['Quanto ainda devo'],
    'para onde|onde foi|categoria': ['Gasto em'],
    'gast|gasto': ['Gasto do mês'],
  };

  /// "quanto sobra?", "quanto gastei no mercado?", "como está o mês?"
  static ChatReply numbers(DemoTurn turn) {
    final words = DemoText.plain(turn.question);
    final category = turn.catalog.categoryIn(turn.question);
    // "quanto gastei no mercado?" é sobre o mercado, não sobre o mês.
    final heads = category != null
        ? ['Gasto em ${category.name},']
        : [
            for (final MapEntry(:key, :value) in _topics.entries)
              if (RegExp(key).hasMatch(words)) ...value,
          ];
    final picked = _numbers(turn, heads.isEmpty ? _summary : heads.take(4));
    if (picked.isNotEmpty) return turn.say(picked.join('\n'));
    return category == null
        ? unknown(turn)
        : turn.say('Ainda não há gasto em ${category.name} neste mês.');
  }

  static const _summary = [
    'Meu saldo agora',
    'Entrou na conta',
    'Saiu da conta',
    'Falta pagar',
    'Saldo depois de pagar tudo',
    'Faltam para pagar tudo',
  ];

  static List<String> _numbers(DemoTurn turn, Iterable<String> heads) => [
    for (final head in heads)
      for (final number in turn.numbers)
        if ('${number['label']}'.startsWith(head))
          '${number['label']}: ${number['reais']}',
  ];

  /// O que a demonstração sabe fazer, com exemplos de frase.
  static const examples =
      'Experimente:\n'
      '• "gastei 12 na padaria"\n'
      '• "era 15" ou "cancela o último"\n'
      '• "paguei 300 no cartão Ipê em 3x ontem"\n'
      '• "recebi o salário de 3200"\n'
      '• "cadastra o cartão Arara, fecha dia 3 e vence dia 10"\n'
      '• "quanto eu tenho agora?"\n'
      '• "o que falta pagar?"';

  /// Oi, ajuda.
  static ChatReply help(DemoTurn turn) => turn.say(
    'Oi, eu sou a Juju. Lanço gastos e entradas, corrijo e cancelo '
    'lançamentos, cuido de cartões, parcelas, dívidas e contas fixas, e '
    'respondo sobre os números do mês.\n$examples',
  );

  /// "o que é sobra?": o trecho da ajuda [topic] que a responde ou, sem
  /// nenhum parecido, os assuntos que a ajuda tem.
  static ChatReply concept(DemoTurn turn, HelpTopic? topic) {
    if (topic != null) return turn.say('${topic.title}: ${topic.text}');
    final titles = HelpRetriever.defaultTopics.map((t) => t.title);
    return turn.say(
      'Sobre como o Cajui conta, eu explico: ${titles.join(', ')}. '
      'Pergunte, por exemplo, "o que é meu saldo?".',
    );
  }

  /// Fora do que a demonstração entende.
  static ChatReply unknown(DemoTurn turn) => turn.say(
    'Nesta demonstração eu entendo frases parecidas com estas. $examples',
  );
}
