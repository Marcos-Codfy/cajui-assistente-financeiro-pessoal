import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// A resposta da Juju escrita para a voz (BL-135). Valores fictícios.
void main() {
  test('BL-135 · o valor vira reais por extenso', () {
    expect(
      SpokenText.of(r'Neste mês ainda sobram R$ 1.240,50.'),
      'Neste mês ainda sobram mil duzentos e quarenta reais e cinquenta '
      'centavos.',
    );
  });

  test('BL-135 · valor sem centavos, sem espaço e negativo', () {
    expect(
      SpokenText.of(r'Lancei R$45 em Mercado'),
      'Lancei quarenta e cinco reais em Mercado.',
    );
    expect(
      SpokenText.of(r'Saldo: -R$ 8,90'),
      'Saldo: menos oito reais e noventa centavos.',
    );
  });

  test('BL-135 · percentual, negrito e lista', () {
    expect(
      SpokenText.of('Já está gasto **72%** da renda:\n- Mercado\n- Luz'),
      'Já está gasto setenta e dois por cento da renda: Mercado. Luz.',
    );
  });

  test('BL-135 · emoji sai, e linha vazia não vira pausa a mais', () {
    expect(SpokenText.of('Pronto 🎉\n\nLancei.'), 'Pronto. Lancei.');
  });
}
