import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/proposal/proposal_desk.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/ledger/ledger_state.dart';
import 'package:test/test.dart';

import 'juju_house.dart';
import 'test_app.dart';
import 'tool_chat_client.dart';

/// Uma casa inventada com cartão, dívida e aluguel, para os testes do
/// cadastro pela conversa. Hoje é 20/09/2026.
final class RegistryHouse {
  new _(this.server, this.client);

  /// Sobe a casa; a IA de mentira responde com [replies], em ordem. [demo]
  /// põe outro cliente no lugar dela, como a Juju de demonstração.
  static Future<RegistryHouse> open(
    List<ChatReply> replies, {
    ProposalDesk? desk,
    ChatClient? demo,
    int monthlyLimit = 1000000,
    Map<int, ChatUnavailable> failures = const {},
  }) async {
    final client = ToolChatClient(replies, failures: failures);
    final server = await TestApp.start(
      assistant: (store) => AssistantService(
        client: demo ?? client,
        budget: TokenBudget(store, monthlyLimit: monthlyLimit),
        breaker: CircuitBreaker(),
        proposals: desk,
      ),
    );
    final house = RegistryHouse._(server, client);
    for (final category in _categories) {
      await house._post('/v1/categories', category);
    }
    await house._post('/v1/cards', card);
    await house._post('/v1/facts', houseBudgetFact());
    await house._post('/v1/facts', houseDebtFact);
    return house;
  }

  /// O servidor.
  final TestApp server;

  /// A IA de mentira.
  final ToolChatClient client;

  /// Um cartão que fecha no dia 3 e vence no dia 10.
  static const card = <String, Object?>{
    'id': 'card-ipe',
    'name': 'Cartão Ipê',
    'closingDay': 3,
    'dueDay': 10,
    'creditLimitCents': 200000,
  };

  static const _categories = <Map<String, Object?>>[
    {
      'id': 'housing',
      'name': 'Moradia',
      'block': 'fixed',
      'groupId': 'home',
      'voucherEligible': false,
    },
    {
      'id': 'groceries',
      'name': 'Mercado',
      'block': 'variable',
      'groupId': 'food',
      'voucherEligible': true,
    },
    {
      'id': 'leisure',
      'name': 'Lazer',
      'block': 'variable',
      'groupId': 'leisure',
      'voucherEligible': false,
    },
    {
      'id': 'other',
      'name': 'Outros',
      'block': 'variable',
      'groupId': 'other',
      'voucherEligible': false,
    },
  ];

  Future<void> _post(String path, Map<String, Object?> body) async {
    final (status, answer) = await server.call(
      'POST',
      path,
      body: body,
      token: server.token(),
    );
    if (status >= 300) throw StateError('$path: $status $answer');
  }

  /// Pergunta [message], do aparelho [device].
  Future<Map<String, Object?>> say(
    String message, {
    String device = 'celular',
    String? proposalId,
    bool draws = false,
    bool voice = false,
    JujuMode? mode,
  }) async {
    final (status, body) = await server.call(
      'POST',
      '/v1/assistant/ask',
      body: {
        'message': message,
        'proposalId': ?proposalId,
        if (voice) 'voice': true,
      },
      token: server.token(),
      headers: {
        'x-cajui-device': device,
        if (draws) AnswerPiece.header: '1',
        JujuMode.header: ?mode?.wire,
      },
    );
    if (status != 200) throw StateError('ask: $status $body');
    return body;
  }

  /// Toca num campo da ficha [proposalId].
  Future<Map<String, Object?>> fill(
    Object? proposalId,
    Map<String, Object?> values, {
    String device = 'celular',
  }) async {
    final (status, body) = await server.call(
      'POST',
      '/v1/assistant/fill',
      body: {'proposalId': proposalId, 'values': values},
      token: server.token(),
      headers: {'x-cajui-device': device},
    );
    if (status != 200) throw StateError('fill: $status $body');
    return body;
  }

  /// O livro refeito do registro, como depois de um reinício: prova que a
  /// gravação foi para o disco no formato certo.
  LedgerState get book => LedgerState(server.store.events);

  /// Os números da casa, do livro refeito.
  Finances get finances => ServerFinances.of(book);

  /// Os cartões ativos.
  List<CreditCard> get cards => finances.money.cards;

  /// Quantos eventos do livro existem, sem contar o consumo da IA.
  int get written => server.store.events
      .where(
        (event) =>
            event.type.startsWith('card.') ||
            event.type.startsWith('entry.') ||
            DeviceFact.types.contains(event.type),
      )
      .length;

  /// O que a IA leu de volta da última ferramenta.
  String get lastToolResult => client.conversations.last.last.content;
}

/// Um pedido da IA para a ferramenta [name].
ChatReply ask(String name, Map<String, Object?> args) => ChatReply(
  content: '',
  toolCalls: [ToolCall(id: 'c-$name', name: name, arguments: args)],
  promptTokens: 1,
  completionTokens: 1,
);

/// Vários pedidos de ferramenta na mesma volta.
ChatReply jujuBoth(List<ToolCall> calls) => ChatReply(
  content: '',
  toolCalls: calls,
  promptTokens: 1,
  completionTokens: 1,
);

/// Pede a ferramenta [tool], diz sim à proposta, e devolve a casa.
Future<RegistryHouse> agreed(String tool, Map<String, Object?> args) async {
  final house = await RegistryHouse.open([ask(tool, args)]);
  final body = await house.say('faz isso');
  expect(body['proposta'], isNotNull, reason: '$body');
  await house.say('sim');
  return house;
}

/// A ferramenta [tool] recusa: nada muda, e a IA lê o motivo, com [reason].
Future<void> refuses(
  String tool,
  Map<String, Object?> args,
  String reason,
) async {
  final house = await RegistryHouse.open([ask(tool, args), jujuText('Certo.')]);
  final before = house.written;
  final body = await house.say('faz isso');
  expect(body.containsKey('proposta'), isFalse);
  expect(house.written, before);
  expect(house.lastToolResult, contains(reason));
}
