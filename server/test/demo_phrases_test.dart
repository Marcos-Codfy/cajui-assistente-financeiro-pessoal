import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/rule_intent_classifier.dart';
import 'package:test/test.dart';

final _catalog = DemoCatalog({
  'categorias': [
    {'id': 'bakery', 'nome': 'Padaria'},
    {'id': 'groceries', 'nome': 'Mercado'},
    {'id': 'health', 'nome': 'Saúde e farmácia'},
    {'id': 'other', 'nome': 'Outros'},
  ],
  'cartoes': [
    {'id': 'card-ipe', 'nome': 'Cartão Ipê'},
    {'id': 'card-jabuti', 'nome': 'Jabuti'},
  ],
  'salarios': [
    {'id': 'ana', 'nome': 'Ana'},
  ],
  'dividas': [
    {'id': 'debt-1', 'credor': 'Banco do bairro'},
  ],
});

void main() {
  final today = LocalDate(2026, 11, 20);

  group('valor, parcelas e data', () {
    test('o valor ignora o dia e as parcelas', () {
      expect(DemoText.cents('paguei 300 em 3x no dia 5'), 30000);
      expect(DemoText.cents('gastei 12,5 na padaria'), 1250);
      expect(DemoText.cents('recebi 1.200,00'), 120000);
      expect(DemoText.cents('cancela o último'), isNull);
    });

    test('parcela única não é parcelado', () {
      expect(DemoText.installments('em 3 vezes'), 3);
      expect(DemoText.installments('10x'), 10);
      expect(DemoText.installments('1x'), isNull);
    });

    test('dia depois de hoje é do mês passado; ninguém lança no futuro', () {
      expect(DemoText.date('foi ontem', today), LocalDate(2026, 11, 19));
      expect(DemoText.date('dia 5', today), LocalDate(2026, 11, 5));
      expect(DemoText.date('dia 31', today), LocalDate(2026, 10, 31));
      expect(DemoText.date('hoje', today), isNull);
    });
  });

  group('categoria e forma de pagamento', () {
    test('pela palavra do dia a dia e pelo nome do cadastro', () {
      expect(_catalog.categoryIn('pão na padaria')?.id, 'bakery');
      expect(_catalog.categoryIn('remédio na drogaria')?.id, 'health');
      expect(_catalog.categoryIn('Supermercado')?.id, 'groceries');
      expect(_catalog.categoryIn('qualquer coisa'), isNull);
    });

    test('o cartão pelo nome próprio; "crédito" sozinho é o primeiro', () {
      expect(_catalog.paymentIn('no ipê'), 'card-ipe');
      expect(_catalog.paymentIn('no jabuti'), 'card-jabuti');
      expect(_catalog.paymentIn('no crédito'), 'card-ipe');
      expect(_catalog.paymentIn('no débito'), 'debito');
      expect(_catalog.paymentIn('gastei 10'), isNull);
    });

    test('a única dívida é achada mesmo sem o nome', () {
      expect(_catalog.debtIn('abati 200')?.id, 'debt-1');
    });
  });

  group('o que a pessoa pediu', () {
    DemoIntent of(String text) =>
        const RuleIntentClassifier().classify(text, _catalog).intent;

    test('gasto, com ou sem verbo', () {
      expect(of('gastei 12 na padaria'), DemoIntent.expense);
      expect(of('12 na padaria'), DemoIntent.expense);
      expect(of('paguei 300 no ipê em 3x'), DemoIntent.expense);
    });

    test('"era 15" corrige e "era farmácia" troca a categoria', () {
      expect(of('era 15'), DemoIntent.correct);
      expect(of('foi ontem'), DemoIntent.correct);
      expect(of('era farmácia'), DemoIntent.recategorize);
      expect(of('muda para mercado'), DemoIntent.recategorize);
    });

    test('perguntas sobre gasto não lançam nada', () {
      expect(of('quanto gastei no mercado?'), DemoIntent.numbers);
      expect(of('o que gastei este mês?'), DemoIntent.list);
      expect(of('o que falta pagar?'), DemoIntent.dueBills);
    });

    test('entrada, dívida, cancelamento e ajuda', () {
      expect(of('recebi 3200 de salário'), DemoIntent.income);
      expect(of('abati 200 do banco'), DemoIntent.debt);
      expect(of('cancela o último'), DemoIntent.cancel);
      expect(of('Paguei Aluguel'), DemoIntent.payBill);
      expect(of('oi'), DemoIntent.help);
      expect(of('qual a capital da França?'), DemoIntent.unknown);
    });
  });
}
