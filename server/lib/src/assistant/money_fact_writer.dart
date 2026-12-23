import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:persistence/persistence.dart';
import 'package:server/src/auth/secure_random.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// Grava, a pedido da Juju, os mesmos fatos que o celular grava: o saldo
/// informado, a conta paga, a meta e a anotação (ADR-034). Descem aos
/// celulares na próxima sincronização, como os de qualquer aparelho.
final class MoneyFactWriter {
  /// Cria o gravador sobre [state] e [store].
  const new({required this.state, required this.store, required this.clock});

  /// A projeção do livro.
  final LedgerState state;

  /// O registro de eventos.
  final EventStore store;

  /// De onde vem a hora.
  final Clock clock;

  /// Guarda [fact].
  Future<void> keep(MoneyFact fact) =>
      append(fact.id, MoneyFactCodec.typeOf(fact), MoneyFactCodec.encode(fact));

  /// Guarda o pagamento de uma fatura.
  Future<void> settle(Settlement settlement) => append(
    'settlement-${settlement.id}',
    DeviceFact.statementSettled,
    CardCodec.encodeSettlement(settlement),
  );

  /// Um identificador novo, com [prefix] na frente.
  String newId(String prefix) {
    final moment = clock.now().millisecondsSinceEpoch.toRadixString(36);
    return 'ia-$prefix-$moment-${SecureRandom.code(4).toLowerCase()}';
  }

  /// Agora, ou logo depois de [known] quando o relógio do celular está
  /// adiantado (ADR-024): quem muda depois de ver a mudança do outro vence.
  DateTime stampAfter(DateTime? known) {
    final now = clock.now();
    return known == null || now.isAfter(known)
        ? now
        : known.add(const Duration(milliseconds: 1));
  }

  /// Guarda o fato [type] de identificador [id], no formato em que o
  /// aparelho o manda.
  Future<void> append(
    String id,
    String type,
    Map<String, Object?> payload,
  ) async {
    final event = await store.append(
      id: 'fact-$id',
      type: type,
      payload: {'id': id, 'payload': payload},
    );
    state.apply(event);
  }
}
