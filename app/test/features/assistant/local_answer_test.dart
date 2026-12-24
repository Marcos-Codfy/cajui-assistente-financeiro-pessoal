import 'package:cajui/src/features/assistant/application/local_answer.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

/// RN-1177 · as perguntas que o celular responde sozinho.
void main() {
  late Finances finances;
  setUp(() async {
    final container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(samplePlanEvents)),
    );
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
    finances = container.read(financesProvider)!;
  });
  String? answer(String question) =>
      LocalAnswer.of(question, finances, testToday);

  for (final question in const [
    'Qual meu saldo?',
    'Juju, qual é o meu saldo agora?',
    'saldo',
    'Quanto eu tenho?',
    'quanto tem na conta',
  ]) {
    test('RN-1177 · saldo: "$question"', () {
      expect(answer(question), startsWith('Seu saldo'));
    });
  }

  for (final question in const [
    'O que falta pagar?',
    'Quanto ainda falta pagar este mês?',
    'quanto eu tenho para pagar',
    'Quais contas faltam pagar?',
  ]) {
    test('RN-1177 · falta pagar: "$question"', () {
      expect(answer(question), startsWith('Falta pagar'));
    });
  }

  for (final question in const [
    'Qual meu saldo se eu comprar um tênis?',
    'Quanto eu tenho de dívida?',
    'Qual o saldo do vale?',
    'Por que meu saldo caiu?',
    'Meu saldo no banco é 300 reais',
    'Quanto falta pagar da fatura?',
    'Sim',
    '',
  ]) {
    test('RN-1177 · segue para a Juju: "$question"', () {
      expect(answer(question), isNull);
    });
  }

  test('RN-1177 · o número é o mesmo do Início', () {
    final money = finances.moneyOn(testToday);
    final digits = answer('saldo')!.replaceAll(RegExp('[^0-9]'), '');
    expect(digits, startsWith('${money.balance.amount.cents.abs()}'));
  });

  test('sem o livro aberto, a pergunta segue para o servidor', () {
    expect(LocalAnswer.of('saldo', null, testToday), isNull);
  });
}
