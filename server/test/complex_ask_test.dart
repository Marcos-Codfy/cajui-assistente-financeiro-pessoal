import 'package:server/src/assistant/engine/complex_ask.dart';
import 'package:test/test.dart';

void main() {
  group('RN-1210 · o que é complexo', () {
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
        expect(ComplexAsk.isIn(question), isTrue, reason: question);
      }
    });

    test('mexer no cadastro e nos ajustes é configuração', () {
      const asks = [
        'cadastra o cartão Arara, fecha 3 e vence 10',
        'muda o limite do cartão Neon pra 2000',
        'coloca a internet como conta fixa',
        'cria uma dívida com o banco em 10 parcelas',
        'apaga a meta da viagem',
        'altera meu salário',
        'troca o vencimento da luz',
        'deixa o app escuro',
        'desliga os lembretes',
        'usa o modo pro',
      ];
      for (final ask in asks) {
        expect(ComplexAsk.isIn(ask), isTrue, reason: ask);
      }
    });

    test('o cartão como forma de pagamento não é configuração', () {
      const spends = [
        'coloca 50 de mercado no cartão Neon',
        'muda pra 30 no cartão',
        'corrige, foi pelo cartão',
        'paguei a fatura do cartão',
        'qual o limite do cartão?',
      ];
      for (final spend in spends) {
        expect(ComplexAsk.isIn(spend), isFalse, reason: spend);
      }
    });

    test('tarefa e consulta de um número só ficam no rápido', () {
      const questions = [
        'gastei 45 no mercado',
        'paguei o plano de saúde',
        'qual meu saldo?',
        'quanto gastei de mercado?',
        'me mostra as contas pra pagar',
        'era 50, não 45',
        'comprei um tênis em 3 vezes',
        'entendi, obrigado',
        'desfaz',
      ];
      for (final question in questions) {
        expect(ComplexAsk.isIn(question), isFalse, reason: question);
      }
    });

    test('mensagem longa conta uma situação, e vai para o mais capaz', () {
      expect(ComplexAsk.isIn('a conta ' * 40), isTrue);
    });

    test('a continuação segue a pergunta de antes, e só ela', () {
      const before = 'como estou?';
      expect(ComplexAsk.isIn('e se eu esperar?', previous: before), isTrue);
      expect(ComplexAsk.isIn('e se eu esperar?'), isFalse);
      expect(ComplexAsk.isIn('e o vale?', previous: 'qual o saldo?'), isFalse);
      expect(ComplexAsk.isIn('qual o saldo?', previous: before), isFalse);
      expect(ComplexAsk.isIn('e paguei 80 de luz', previous: before), isFalse);
    });
  });
}
