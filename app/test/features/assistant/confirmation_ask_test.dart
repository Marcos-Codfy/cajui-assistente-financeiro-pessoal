import 'package:cajui/src/features/assistant/application/confirmation_ask.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Sim" e "Não" só debaixo do que um sim ou um não responde.
void main() {
  for (final text in const [
    r'Lanço R$ 1.800,00 como parcela da dívida?',
    'Achei a padaria de ontem. Posso cancelar?',
    'Quer que eu marque a luz como paga?',
    'É outro gasto?',
    'Já existe um salário igual. É outro recebimento?',
    r'É aquele lançamento de R$ 90,00?',
    'Entendi Mercado, no Pix, hoje. Certo?',
    'Marco a fatura como paga ou não?',
    'Vou registrar no débito.\nConfirma?',
  ]) {
    test('pede confirmação: "$text"', () {
      expect(ConfirmationAsk.isIn(text), isTrue);
    });
  }

  for (final text in const [
    'Qual das duas contas?',
    'Achei duas contas de luz. Qual das duas eu marco?',
    'Lanço no débito ou no Pix?',
    'Quanto foi?',
    'Em que dia foi? Confirma para mim?',
    'Como você pagou?',
    'O que você quer lançar?',
    'E a internet?',
    r'Lancei R$ 50,00 em Padaria.',
    'Posso cancelar? Se preferir, faça pelo Meu mês.',
    '',
    '?',
  ]) {
    test('não pede: "$text"', () {
      expect(ConfirmationAsk.isIn(text), isFalse);
    });
  }
}
