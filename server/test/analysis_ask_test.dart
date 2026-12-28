import 'package:server/src/assistant/engine/analysis_ask.dart';
import 'package:test/test.dart';

void main() {
  group('RN-1210 · o que pede análise', () {
    test('conselho, comparação, plano e "como estou"', () {
      const questions = [
        'Como estou?',
        'como tá meu mês',
        'o que você acha do meu mês?',
        'oq vc sugere pra eu economizar',
        'me ajuda a sair das dívidas',
        'Vale a pena quitar agora?',
        'é melhor pagar a fatura ou guardar?',
        'posso comprar um tênis de 300?',
        'dá pra parcelar em 10?',
        'onde eu tô gastando mais',
        'gastei mais que no mês passado?',
        'por que meu saldo caiu?',
        'faz um relatório de novembro',
        'analisa meus gastos com calma',
        'como faço pra juntar 2 mil',
        'não entendi esse valor',
      ];
      for (final question in questions) {
        expect(AnalysisAsk.isIn(question), isTrue, reason: question);
      }
    });

    test('tarefa e consulta de um número só ficam no rápido', () {
      const questions = [
        'gastei 45 no mercado',
        'paguei o plano de saúde',
        'qual meu saldo?',
        'quanto gastei de mercado?',
        'me mostra as contas pra pagar',
        'cadastra o cartão Arara, fecha 3 e vence 10',
        'era 50, não 45',
        'comprei um tênis em 3 vezes',
        'entendi, obrigado',
        'deixa o app escuro',
        'usa o modo pro',
        'desfaz',
      ];
      for (final question in questions) {
        expect(AnalysisAsk.isIn(question), isFalse, reason: question);
      }
    });

    test('mensagem longa conta uma situação, e vai para o mais capaz', () {
      expect(AnalysisAsk.isIn('a conta ' * 40), isTrue);
    });

    test('a continuação segue a pergunta de antes, e só ela', () {
      const before = 'como estou?';
      expect(AnalysisAsk.isIn('e se eu esperar?', previous: before), isTrue);
      expect(AnalysisAsk.isIn('e se eu esperar?'), isFalse);
      expect(AnalysisAsk.isIn('e o vale?', previous: 'qual o saldo?'), isFalse);
      expect(AnalysisAsk.isIn('qual o saldo?', previous: before), isFalse);
      expect(AnalysisAsk.isIn('e paguei 80 de luz', previous: before), isFalse);
    });
  });
}
