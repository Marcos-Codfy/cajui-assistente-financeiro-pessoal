import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/ensemble_intent_classifier.dart';
import 'package:server/src/demo/nlp/help_retriever.dart';
import 'package:test/test.dart';

import 'corpus/eval_house.dart';

void main() {
  final classifier = EnsembleIntentClassifier.trained();
  DemoIntent of(String text) =>
      classifier.classify(text, EvalHouse.catalog).intent;

  group('pedido pelo conjunto (TF-IDF + Naive Bayes + regras)', () {
    test('os pedidos de sempre continuam certos', () {
      expect(of('gastei 12 na padaria'), DemoIntent.expense);
      expect(of('recebi 3200 de salário'), DemoIntent.income);
      expect(of('cancela o último'), DemoIntent.cancel);
      expect(of('o que falta pagar?'), DemoIntent.dueBills);
    });

    test('as frases que a própria Juju sugere são lidas certo', () {
      // Estão na mensagem de ajuda: quem testa a demonstração começa por
      // elas, e errar uma delas é o pior primeiro contato.
      expect(of('gastei 12 na padaria'), DemoIntent.expense);
      expect(of('era 15'), DemoIntent.correct);
      expect(of('paguei 300 no cartão Ipê em 3x ontem'), DemoIntent.expense);
      expect(of('recebi o salário de 3200'), DemoIntent.income);
      expect(of('quanto sobra este mês?'), DemoIntent.numbers);
      expect(of('o que gastei este mês?'), DemoIntent.list);
    });

    test('as sugestões que o app mostra na conversa também', () {
      expect(of('Gastei 35 no mercado'), DemoIntent.expense);
      expect(of('Quanto sobra neste mês?'), DemoIntent.numbers);
      expect(of('Para onde foi o dinheiro deste mês?'), DemoIntent.numbers);
      expect(of('O que falta pagar?'), DemoIntent.dueBills);
      expect(of('Paguei Aluguel'), DemoIntent.payBill);
    });

    test('frase sem nada conhecido não vira pedido que grava', () {
      expect(of('xpto zzz'), DemoIntent.unknown);
    });

    test('abaixo do limite de confiança, a resposta é não sei', () {
      const strict = (
        tfIdfWeight: 1.0,
        bayesWeight: 1.0,
        ruleWeight: 1.0,
        alpha: 1.0,
        centroids: false,
        subwords: false,
        threshold: 1.01,
      );
      final doubtful = EnsembleIntentClassifier.trained(settings: strict);
      final guess = doubtful.classify(
        'gastei 12 na padaria',
        EvalHouse.catalog,
      );
      expect(guess.intent, DemoIntent.unknown);
      expect(guess.confidence, lessThan(1.01));
    });

    test('a confiança fica sempre entre 0 e 1', () {
      for (final text in ['oi', 'era 15', 'paguei 300 no ipê em 3x', '']) {
        final scores = classifier.scores(text, EvalHouse.catalog);
        for (final score in scores.values) {
          expect(score, inInclusiveRange(0, 1));
        }
      }
    });
  });

  group('ajuda "Como o Cajui conta"', () {
    final help = HelpRetriever.of();

    test('acha o assunto pela pergunta, dita com outras palavras', () {
      expect(
        help.answer('cartão conta como despesa?')?.title,
        'Cartão de crédito',
      );
      expect(
        help.answer('o vale soma com o dinheiro?')?.title,
        'Vale alimentação',
      );
      expect(help.answer('quando sincroniza?')?.title, 'Sincronização');
    });

    test('pergunta sem nada parecido não inventa resposta', () {
      expect(help.answer('qual a capital da frança'), isNull);
    });

    test('nenhum texto tem valor em reais, que a conferência barraria', () {
      for (final topic in HelpRetriever.defaultTopics) {
        expect(topic.text, isNot(contains(r'R$')));
        expect(topic.text, isNot(matches(RegExp(r'\d'))));
      }
    });
  });
}
