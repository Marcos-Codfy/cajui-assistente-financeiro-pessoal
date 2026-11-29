import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_text.dart';

/// O que a pessoa pediu à Juju de demonstração.
///
/// A ordem da leitura importa: "era 15" tem valor e não é gasto novo, e
/// "quanto gastei?" fala de gasto sem lançar nada.
enum DemoIntent {
  /// Oi, ajuda, o que você faz.
  help,

  /// Cancelar ou desfazer o último lançamento.
  cancel,

  /// Corrigir valor, data ou forma do último lançamento.
  correct,

  /// Trocar a categoria do último lançamento.
  recategorize,

  /// Dinheiro que entrou: salário, vale, avulso.
  income,

  /// Pagar parte de uma dívida do cadastro.
  debt,

  /// Gasto novo.
  expense,

  /// Pagar uma conta do mês pelo nome, sem dizer o valor: "paguei Aluguel".
  payBill,

  /// O que ainda falta pagar no mês.
  dueBills,

  /// Os lançamentos do mês.
  list,

  /// Pergunta sobre os números do mês.
  numbers,

  /// Nada que a demonstração reconheça.
  unknown;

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

  /// Lê o pedido de [text] com o [catalog] da casa.
  static DemoIntent of(String text, DemoCatalog catalog) {
    final words = DemoText.plain(text).trim();
    final amount = DemoText.cents(text) != null;
    if (_help.hasMatch(words) && !amount) return help;
    if (_cancel.hasMatch(words)) return cancel;
    if (_correction.hasMatch(words)) return _fix(text, words, catalog);
    if (_recategorize.hasMatch(words)) return recategorize;
    if (amount) return _withAmount(text, words, catalog);
    if (_due.hasMatch(words)) return dueBills;
    if (_list.hasMatch(words)) return list;
    // "paguei aluguel" paga a conta; "quanto gastei?" só pergunta.
    final asks = words.contains('?') || words.startsWith(_question);
    if (_spent.hasMatch(words) && !asks) return payBill;
    return _numbers.hasMatch(words) ? numbers : unknown;
  }

  /// "era 15", "foi ontem", "foi no débito" corrigem; "era farmácia" troca
  /// a categoria.
  static DemoIntent _fix(String text, String words, DemoCatalog catalog) {
    final changes =
        DemoText.cents(text) != null ||
        DemoText.mentionsDate(text) ||
        catalog.paymentIn(text) != null;
    if (changes) return correct;
    return catalog.categoryIn(text) != null ? recategorize : unknown;
  }

  /// Frase com valor: entrada, dívida ou gasto. Valor com categoria e sem
  /// verbo ("12 na padaria") também é gasto.
  static DemoIntent _withAmount(
    String text,
    String words,
    DemoCatalog catalog,
  ) {
    if (_income.hasMatch(words)) return income;
    if (_debt.hasMatch(words)) return debt;
    if (_spent.hasMatch(words)) return expense;
    return catalog.categoryIn(text) != null ? expense : unknown;
  }
}
