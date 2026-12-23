import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/intent_classifier.dart';
import 'package:server/src/demo/registry/registry_phrase.dart';

/// A leitura do pedido por expressões regulares em cascata, a primeira que a
/// demonstração teve.
///
/// Continua aqui por dois motivos: é a linha de base da avaliação (quanto o
/// classificador estatístico ganha sobre ela) e é um dos votos do conjunto,
/// porque algumas regras fortes, como "frase com valor e verbo de gasto",
/// acertam quase sempre. A ordem importa: "era 15" tem valor e não é gasto
/// novo, e "quanto gastei?" fala de gasto sem lançar nada.
final class RuleIntentClassifier implements IntentClassifier {
  /// Cria o classificador por regras.
  const new();

  static final _help = RegExp(
    r'^(oi|ola|opa|bom dia|boa tarde|boa noite|ajuda|help)\b'
    '|o que (voce|vc) (faz|sabe)|como (funciona|usar|uso)',
  );
  static final _cancel = RegExp(
    r'\b(cancel\w*|apag\w*|exclu\w*|remov\w*|desfa\w*)\b'
    '|lancei duas vezes|nao era isso',
  );
  static final _correction = RegExp(
    r'^(era|eram|foi|na verdade|corrig\w*|errei|ops|opa,? era)\b',
  );
  static final _recategorize = RegExp(
    r'\b(mud\w*|troc\w*)\b.*\b(categoria|para|pra)\b',
  );
  static final _income = RegExp(
    r'\b(recebi|caiu|entrou|entraram|ganhei|depositaram|pingou)\b',
  );
  static final _debt = RegExp(
    r'\b(abat\w*|amortiz\w*|quitei)\b'
    r'|paguei .*\b(divida|emprestimo|financiamento|parcela do)\b',
  );
  static final _spent = RegExp(
    r'\b(gastei|paguei|comprei|lanca|lance|lancar|torrei|custou|saiu)\b',
  );
  static final _due = RegExp(
    r'contas? a pagar|falta pagar|tenho (que|pra) pagar|venc\w*|pendente',
  );
  static final _list = RegExp(
    'lancamentos|o que (eu )?gastei|meus gastos|ultimos gastos|historico'
    '|gastos do mes|mostra',
  );
  static final _numbers = RegExp(
    r'sobr\w*|fechar|falta|quanto|renda|salario|fixas|assinatura|vale|divida'
    '|planilha|resumo|como (esta|estou|ta|anda)|saldo|mes',
  );

  static final _question = RegExp('quanto|o que|qual|quando|onde|como');

  @override
  IntentGuess classify(String text, DemoCatalog catalog) =>
      (intent: _read(text, catalog), confidence: 1);

  static DemoIntent _read(String text, DemoCatalog catalog) {
    final words = DemoText.plain(text).trim();
    final amount = DemoText.cents(text) != null;
    if (_help.hasMatch(words) && !amount) return DemoIntent.help;
    final registry = RegistryPhrase.intentOf(text, catalog);
    if (registry != null) return registry;
    if (_cancel.hasMatch(words)) return DemoIntent.cancel;
    if (_correction.hasMatch(words)) return _fix(text, catalog);
    if (_recategorize.hasMatch(words)) return DemoIntent.recategorize;
    if (amount) return _withAmount(text, words, catalog);
    if (_due.hasMatch(words)) return DemoIntent.dueBills;
    if (_list.hasMatch(words)) return DemoIntent.list;
    // "paguei aluguel" paga a conta; "quanto gastei?" só pergunta.
    final asks = words.contains('?') || words.startsWith(_question);
    if (_spent.hasMatch(words) && !asks) return DemoIntent.payBill;
    return _numbers.hasMatch(words) ? DemoIntent.numbers : DemoIntent.unknown;
  }

  /// "era 15", "foi ontem", "foi no débito" corrigem; "era farmácia" troca
  /// a categoria.
  static DemoIntent _fix(String text, DemoCatalog catalog) {
    final changes =
        DemoText.cents(text) != null ||
        DemoText.mentionsDate(text) ||
        catalog.paymentIn(text) != null;
    if (changes) return DemoIntent.correct;
    return catalog.categoryIn(text) != null
        ? DemoIntent.recategorize
        : DemoIntent.unknown;
  }

  /// Frase com valor: entrada, dívida ou gasto. Valor com categoria e sem
  /// verbo ("12 na padaria") também é gasto.
  static DemoIntent _withAmount(
    String text,
    String words,
    DemoCatalog catalog,
  ) {
    if (_income.hasMatch(words)) return DemoIntent.income;
    if (_debt.hasMatch(words)) return DemoIntent.debt;
    if (_spent.hasMatch(words)) return DemoIntent.expense;
    return catalog.categoryIn(text) != null
        ? DemoIntent.expense
        : DemoIntent.unknown;
  }
}
