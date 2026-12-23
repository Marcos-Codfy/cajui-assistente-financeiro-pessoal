import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('RN-732 · o que a pessoa diz à Juju', () {
    test('o saldo e o "tenho na conta" chegam inteiros', () {
      for (final said in [
        'conferi no banco e o saldo é 1.790,35',
        'tenho na conta 1500',
        'saldo da conta 2.000,00',
      ]) {
        expect(PiiRedactor.redactSpeech(said), said);
      }
    });

    test('o número da conta, o CPF e os nomes da casa continuam de fora', () {
      final masked = PiiRedactor.redactSpeech(
        'mandei para o Marcos, conta 12345-6, cpf 123.456.789-09',
        householdNames: ['Marcos'],
      );
      expect(masked, isNot(contains('Marcos')));
      expect(masked, isNot(contains('12345')));
      expect(masked, isNot(contains('456')));
    });

    test('no extrato, o saldo segue mascarado', () {
      expect(
        PiiRedactor.redact('SALDO DO DIA 1.790,35'),
        isNot(contains('1.790')),
      );
    });
  });
}
