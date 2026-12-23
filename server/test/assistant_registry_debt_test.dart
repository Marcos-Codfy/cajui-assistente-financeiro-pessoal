import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

const Map<String, Object?> _loan = {
  'credor': 'Loja do Zeca',
  'tipo': 'emprestimo',
  'valor_parcela_centavos': 15000,
  'total_parcelas': 10,
  'parcelas_pagas': 2,
  'dia_vencimento': 25,
};

void main() {
  group('RN-1173 · dívida pela conversa', () {
    test('parcelada: 2 de 10 pagas, e a próxima vence neste mês', () async {
      final house = await agreed('cadastrar_divida', _loan);

      final debt = house.finances.debts.last;
      expect(debt.creditor, 'Loja do Zeca');
      expect((debt.paidInstallments, debt.totalInstallments), (2, 10));
      // Hoje é dia 20 e vence no 25: a terceira é a de setembro.
      expect(debt.firstMonth, const BudgetMonth(2026, 7));
      expect(debt.definedAt, isNotNull);
    });

    test('pelo saldo, sem número de parcelas', () async {
      final house = await agreed('cadastrar_divida', {
        'credor': 'Conta de água velha',
        'tipo': 'conta_atrasada',
        'saldo_centavos': 48000,
      });

      expect(
        house.finances.debts.last.informedBalance,
        const Money.fromCents(48000),
      );
    });

    test('pelo saldo, a proposta não mostra parcela nem vencimento que '
        'ninguém disse', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_divida', {'credor': 'Oficina', 'saldo_centavos': 48000}),
      ]);

      final body = await house.say('devo 480 na oficina');
      final lines = '${(body['proposta']! as Map)['linhas']}';

      expect(lines, contains('480,00'));
      expect(lines, isNot(contains('parcela')));
      expect(lines, isNot(contains('Vencimento')));
    });

    test('corrigir preserva o valor para quitar, e uma correção não apaga a '
        'outra', () async {
      final house = await RegistryHouse.open([
        ask('corrigir_divida', {
          'divida_id': 'debt-1',
          'valor_para_quitar_centavos': 90000,
        }),
        ask('corrigir_divida', {'divida_id': 'debt-1', 'credor': 'Banco novo'}),
      ]);
      await house.say('o banco quita por 900');
      await house.say('sim');
      await house.say('o nome é Banco novo');
      await house.say('sim');

      final debt = house.finances.debts.single;
      expect(debt.creditor, 'Banco novo');
      expect(debt.payoffQuote!.amount, const Money.fromCents(90000));
      expect(debt.totalInstallments, 12);
      expect(debt.firstMonth, const BudgetMonth(2026, 4));
    });

    test('apagar some das contas, e desfazer devolve', () async {
      final house = await RegistryHouse.open([
        ask('apagar_cadastro', {'tipo': 'divida', 'id': 'debt-1'}),
        ask('desfazer_cadastro', {'tipo': 'divida', 'id': 'debt-1'}),
        jujuText('Voltou.'),
      ]);
      await house.say('apaga a dívida do banco');
      await house.say('pode apagar');
      expect(house.finances.debts, isEmpty);

      await house.say('desfaz');
      expect(house.finances.debts.single.id, 'debt-1');
    });

    test('pagas além do total, saldo em dívida parcelada e tipo estranho são '
        'recusados', () async {
      await refuses('cadastrar_divida', {
        ..._loan,
        'parcelas_pagas': 11,
      }, 'não cabem');
      await refuses('corrigir_divida', {
        'divida_id': 'debt-1',
        'saldo_centavos': 1000,
      }, 'parcelada');
      await refuses('cadastrar_divida', {..._loan, 'tipo': 'agiota'}, 'tipo');
      await refuses('apagar_cadastro', {'tipo': 'casa', 'id': 'x'}, 'tipo');
    });
  });

  group('RN-1173 · conta fixa pela conversa', () {
    const internet = {
      'nome': 'Internet',
      'valor_centavos': 9000,
      'dia_vencimento': 15,
      'categoria_id': 'housing',
    };

    test('cadastrar grava o plano inteiro, sem perder o resto', () async {
      final house = await agreed('cadastrar_conta_fixa', internet);

      final plan = house.finances.plan;
      expect(plan.lines.map((line) => line.name), ['Aluguel', 'Internet']);
      expect(plan.salaries, hasLength(2));
      expect(plan.voucher, const Money.fromCents(50000));
      expect(plan.titheBasisPoints, 1000);
      expect(plan.definedAt!.isAfter(DateTime.utc(2026, 9)), isTrue);
    });

    test('corrigir muda a linha, encerrar tira, e desfazer devolve como '
        'estava', () async {
      final house = await RegistryHouse.open([
        ask('corrigir_conta_fixa', {
          'conta_fixa_id': 'aluguel',
          'valor_centavos': 110000,
          'dia_vencimento': 8,
        }),
        ask('apagar_cadastro', {'tipo': 'conta_fixa', 'id': 'aluguel'}),
        ask('desfazer_cadastro', {'tipo': 'conta_fixa', 'id': 'aluguel'}),
        jujuText('Voltou.'),
      ]);
      await house.say('o aluguel subiu para 1100 e vence dia 8');
      await house.say('sim');
      final line = house.finances.plan.lines.single;
      expect((line.amount.cents, line.dueDay), (110000, 8));

      await house.say('saí do apartamento, encerra o aluguel');
      await house.say('sim');
      expect(house.finances.plan.lines, isEmpty);
      expect(house.finances.plan.salaries, hasLength(2));

      await house.say('desfaz');
      expect(house.finances.plan.lines.single.amount.cents, 110000);
    });

    test('duas propostas de aparelhos diferentes: a segunda parte do plano '
        'já mudado', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_conta_fixa', internet),
        ask('cadastrar_conta_fixa', {...internet, 'nome': 'Água'}),
      ]);
      await house.say('cadastra a internet');
      await house.say('cadastra a água', device: 'tablet');
      await house.say('sim');
      await house.say('sim', device: 'tablet');

      expect(house.finances.plan.lines.map((line) => line.name), [
        'Aluguel', 'Internet', 'Água', //
      ]);
    });

    test('categoria desconhecida, vale em moradia e conta repetida são '
        'recusados', () async {
      await refuses('cadastrar_conta_fixa', {
        ...internet,
        'categoria_id': 'nada',
      }, 'categoria desconhecida');
      await refuses('cadastrar_conta_fixa', {
        ...internet,
        'forma': 'vale',
      }, 'vale');
      await refuses('cadastrar_conta_fixa', {
        ...internet,
        'nome': 'ALUGUEL',
      }, 'já existe');
    });
  });

  test('RN-340 · pagar a fatura e desfazer: a conta volta a ficar em aberto, '
      'e desfazer de novo é recusado', () async {
    final house = await RegistryHouse.open([
      ask('lancar_despesa', {
        'valor_centavos': 20000,
        'categoria_id': 'leisure',
        'forma': 'card-ipe',
        'data': '2026-08-20',
      }),
      jujuText('Lancei.'),
      ask('pagar_conta', {'conta_id': 'statement:card-ipe:2026-09'}),
      jujuText('Paga.'),
    ]);
    await house.say('gastei 200 no Ipê em agosto');
    final paid = await house.say('paguei a fatura do Ipê');
    final id = '${((paid['actions']! as List).single as Map)['id']}';
    expect(house.finances.money.settlements, hasLength(1));

    house.client.replies.addAll([
      ask('cancelar_lancamento', {'id': id}),
      jujuText('Desfiz.'),
      ask('cancelar_lancamento', {'id': id}),
      jujuText('Já estava desfeito.'),
    ]);
    final undone = await house.say('desfaz o pagamento');
    expect(
      (undone['actions']! as List).single,
      containsPair('kind', 'paymentUndone'),
    );
    expect(house.finances.money.settlements, isEmpty);

    final again = await house.say('desfaz o pagamento');
    expect(again['actions'], isEmpty);
  });
}
