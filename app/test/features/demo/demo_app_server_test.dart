import 'dart:io';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/storage/event_store_opener_file.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/infrastructure/http_assistant_gateway.dart';
import 'package:cajui/src/features/auth/infrastructure/cajui_api.dart';
import 'package:cajui/src/features/auth/infrastructure/no_device_key_store.dart';
import 'package:cajui/src/features/demo/application/demo_book.dart';
import 'package:cajui/src/features/demo/application/demo_seed.dart';
import 'package:cajui/src/features/demo/infrastructure/demo_access_key.dart';
import 'package:cajui/src/features/demo/infrastructure/in_process_client.dart';
import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/sync_providers.dart';
import 'package:cajui/src/features/ledger/infrastructure/cajui_ledger_api.dart';
import 'package:cajui/src/features/ledger/infrastructure/remote_ledger_journal.dart';
import 'package:cajui/src/features/statements/infrastructure/http_statement_page_source.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:server/demo.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

/// O app de demonstração inteiro, menos a tela: o livro inventado, a
/// subida pelo `CajuiApi` de sempre e o servidor de verdade no mesmo
/// processo, com a Juju de demonstração.
Future<(ProviderContainer, HttpAssistantGateway, MemoryLedgerJournal, CajuiApi)>
_demo(LocalDate today) async {
  final data = Directory.systemTemp.createTempSync('cajui-demo-');
  addTearDown(() => data.deleteSync(recursive: true));
  final api = CajuiApi(
    baseUrl: Uri.parse('http://demo.cajui.local'),
    keys: const DemoAccessKey(),
    identity: const NoDeviceKeyStore(),
    client: InProcessClient(DemoServer.handler(await openEventStoreAt(data))),
  );
  final journal = MemoryLedgerJournal();
  await DemoSeed.plantIn(journal, today);
  final container = ProviderContainer(
    overrides: testOverrides(
      journal: journal,
      today: today,
      uplink: CajuiLedgerApi(api),
      downlink: RemoteLedgerJournal(
        api,
        categoryOf: DefaultCatalog.emptyBook.categoryOf,
      ),
    ),
  );
  addTearDown(container.dispose);
  return (container, HttpAssistantGateway(api), journal, api);
}

Future<String> _ask(HttpAssistantGateway juju, String message) async {
  final reply = await juju.ask(message);
  return reply is AssistantAnswered ? reply.text : '$reply';
}

void main() {
  // O dia de Brasília, o mesmo que o servidor embutido usa. Com o relógio
  // local, a CI (em UTC) via o dia seguinte entre 21h e meia-noite, e o
  // servidor recusava os lançamentos de "hoje" como data no futuro.
  final today = BusinessTime.dateOf(DateTime.now());

  test('o mês inventado sobe ao servidor embutido sem erro, e a Juju '
      'responde com os números dele', () async {
    final (container, juju, _, _) = await _demo(today);
    final book = await container.read(ledgerProvider.future);

    final sync = await container.read(ledgerSyncProvider).run(book);

    expect(sync.error, isNull);
    expect(sync.sent, greaterThan(0));
    final said = await _ask(juju, 'quanto sobra este mês?');
    expect(said, anyOf(contains('Sobra do mês'), contains('Faltam')));
  });

  test('a Juju lança no servidor embutido e o gasto desce para o '
      'aparelho', () async {
    final (container, juju, _, _) = await _demo(today);
    final sync = container.read(ledgerSyncProvider);
    await sync.run(await container.read(ledgerProvider.future));

    final said = await _ask(juju, 'gastei 12 na padaria');
    await sync.run(await container.read(ledgerProvider.future));

    expect(said, contains('Padaria'));
    final book = await container.read(ledgerProvider.future);
    expect(
      book.entries.where((entry) => entry.amount.cents == 1200),
      hasLength(1),
    );
  });

  test('"Paguei Aluguel", a sugestão do próprio app, lança a conta com o '
      'valor dela; "para onde foi" mostra o gasto por categoria', () async {
    final (container, juju, _, _) = await _demo(today);
    await container
        .read(ledgerSyncProvider)
        .run(await container.read(ledgerProvider.future));

    final paid = await _ask(juju, 'Paguei Aluguel');
    final where = await _ask(juju, 'Para onde foi o dinheiro deste mês?');

    expect(paid, startsWith('Lancei Aluguel'));
    expect(paid, contains('1.400,00'));
    expect(where, contains('Gasto em'));
  });

  test('o extrato em tabela é lido na demonstração: gasto com categoria, '
      'entrada e pagamento de fatura', () async {
    final (container, _, _, api) = await _demo(today);
    await container
        .read(ledgerSyncProvider)
        .run(await container.read(ledgerProvider.future));

    final outcome = await HttpStatementPageSource(api).read(
      const StatementPageRequest(
        lines: [
          'BANCO EXEMPLO - EXTRATO',
          '01/11 ASSAI ATACADISTA 312,40',
          '06/11 TED RECEBIDA BETO 2.400,00',
          '09/11 DROGARIA SAO JOAO 37,80',
          '10/11 PAGAMENTO DE FATURA 1.180,00',
          'SALDO DO DIA 900,00',
        ],
        page: 1,
        pageCount: 1,
      ),
      knowsCategory: (_) => true,
    );

    expect(outcome.failure, isNull);
    final movements = outcome.reply!.movements;
    expect(movements, hasLength(4));
    expect(movements.first.categoryId, 'groceries');
    expect(movements[1].kind, StatementLineKind.income);
    expect(movements[2].categoryId, 'health');
    expect(movements[3].kind, StatementLineKind.cardPayment);
  });

  test('reabrir o app não planta o livro de novo', () async {
    final (_, _, journal, _) = await _demo(today);

    await DemoSeed.plantIn(journal, today);

    expect(await journal.readAll(), hasLength(DemoBook.events(today).length));
  });
}
