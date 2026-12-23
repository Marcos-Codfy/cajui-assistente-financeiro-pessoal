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

  test('travessão e parênteses viram a pausa de uma vírgula', () {
    expect(
      SpokenText.of(r'Falta a luz — que venceu — e a fatura (R$ 8,00) do mês.'),
      'Falta a luz, que venceu, e a fatura, oito reais, do mês.',
    );
    expect(
      SpokenText.of(r'Falta a fatura (R$ 8,00). E a luz (R$ 9,00), hoje (sim)'),
      'Falta a fatura, oito reais. E a luz, nove reais, hoje, sim.',
    );
  });

  test('a data é dita com o mês, e o que não é data fica como está', () {
    expect(SpokenText.of('Venceu em 08/12.'), 'Venceu em oito de dezembro.');
    expect(SpokenText.of('Dia 01/03.'), 'Dia primeiro de março.');
    expect(
      SpokenText.of('Até 5/06/2027.'),
      'Até cinco de junho de dois mil e vinte e sete.',
    );
    expect(SpokenText.of('Parcela 3/24 e 2/3.'), 'Parcela 3/24 e 2/3.');
    expect(SpokenText.of('É a parcela 3/12.'), 'É a parcela 3/12.');
  });

  test('auditoria · o hífen do marcador e do travessão não vira "menos"', () {
    expect(
      SpokenText.of(r'- R$ 120,00 no mercado'),
      'cento e vinte reais no mercado.',
    );
    expect(
      SpokenText.of(r'Mercado - R$ 120,00'),
      'Mercado - cento e vinte reais.',
    );
  });

  test('auditoria · valor sem separador de milhar é lido inteiro', () {
    expect(
      SpokenText.of(r'Gastou R$ 1500,00.'),
      'Gastou mil e quinhentos reais.',
    );
  });

  test('auditoria · percentual com zero depois da vírgula', () {
    expect(
      SpokenText.of('Juros de 7,05%'),
      'Juros de sete vírgula zero cinco por cento.',
    );
  });

  group('voz · a versão curta, para o ouvido', () {
    test('resposta curta é falada inteira', () {
      expect(
        SpokenText.forEar(r'Sobram R$ 51,00. Faltam 3 contas.'),
        'Sobram cinquenta e um reais. Faltam 3 contas.',
      );
    });

    test('mais de duas frases: fala duas e manda ler o resto', () {
      expect(
        SpokenText.forEar('Primeira. Segunda. Terceira. Quarta.'),
        'Primeira. Segunda. ${SpokenText.onScreen}',
      );
    });

    test('a lista fica só na tela', () {
      expect(
        SpokenText.forEar('Faltam pagar:\n- Luz\n- Internet'),
        'Faltam pagar: ${SpokenText.onScreen}',
      );
    });
  });
  group('BL-138 · o que falta dizer depois dos pedaços', () {
    test('com uma frase já dita, falta a segunda e o aviso da tela', () {
      expect(
        SpokenText.restForEar('Primeira. Segunda. Terceira.', ['Primeira.']),
        'Segunda. ${SpokenText.onScreen}',
      );
    });

    test('com as duas já ditas e nada a mais, não falta nada', () {
      expect(
        SpokenText.restForEar('Primeira. Segunda.', ['Primeira.', 'Segunda.']),
        isEmpty,
      );
    });

    test('lista depois do texto: só o aviso, a lista não é falada', () {
      expect(
        SpokenText.restForEar('Faltam pagar.\n- Luz\n- Internet', [
          'Faltam pagar.',
        ]),
        SpokenText.onScreen,
      );
    });

    test('o valor dito aos pedaços bate com o da resposta inteira', () {
      expect(
        SpokenText.restForEar(r'Sobram R$ 51,00. Faltam 3 contas.', [
          r'Sobram R$ 51,00.',
        ]),
        'Faltam 3 contas.',
      );
    });

    test('resposta refeita no caminho: o que já se ouviu fica, e nada se '
        'emenda', () {
      expect(
        SpokenText.restForEar('Tudo certo com o mês.', ['Sobram mil reais.']),
        isNull,
      );
    });

    test('linha de lista é reconhecida, frase comum não', () {
      expect(SpokenText.startsList(r'- Luz R$ 120'), isTrue);
      expect(SpokenText.startsList('1. Luz'), isTrue);
      expect(SpokenText.startsList(r'Mercado - R$ 120'), isFalse);
    });
  });
  group('revisão de 07/12 · o que falta dizer', () {
    test('número com ponto de milhar não conta como duas frases', () {
      expect(
        SpokenText.restForEar(
          'Você fez 1.500 lançamentos. Sobrou pouco. Mais uma.',
          ['Você fez 1.500 lançamentos.', 'Sobrou pouco.'],
        ),
        SpokenText.onScreen,
      );
    });

    test('mais pedaços ditos que o limite não quebra a conta', () {
      expect(
        SpokenText.restForEar('Um. Dois. Três.', ['Um.', 'Dois.', 'Três.']),
        SpokenText.onScreen,
      );
    });

    test('a versão curta não corta no ponto de milhar', () {
      expect(
        SpokenText.forEar('Você fez 1.500 lançamentos. Sobrou pouco.'),
        'Você fez 1.500 lançamentos. Sobrou pouco.',
      );
    });
  });
}
