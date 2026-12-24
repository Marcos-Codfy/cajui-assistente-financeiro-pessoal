import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/ledger/fingerprint.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// Grava cartão, dívida, plano e remoção pelos mesmos fatos do aparelho
/// (RN-1173), para a mudança chegar aos outros celulares na sincronização.
///
/// Cada fato leva o carimbo da versão, sempre depois do último conhecido: quem
/// muda depois de ver a mudança do outro vence (ADR-024).
final class RegistryWriter {
  /// Cria o gravador sobre [facts].
  const new(this.facts);

  /// Por onde os fatos são gravados.
  final MoneyFactWriter facts;

  /// A projeção do livro.
  LedgerState get state => facts.state;

  /// Hoje.
  LocalDate get today => facts.clock.today();

  /// Os números da casa agora.
  Finances get finances => ServerFinances.of(state);

  /// Um identificador novo.
  String newId(String prefix) => facts.newId(prefix);

  /// Guarda a versão nova de [card].
  Future<void> card(CreditCard card) async {
    final known = state.catalog.cardVersion(card.id)?.definedAt;
    final payload = CatalogVersion.stamped(
      CardCodec.encodeCard(card),
      facts.stampAfter(known),
    );
    final event = await facts.store.append(
      id: 'card-${card.id}-${Fingerprint.of(payload)}',
      type: LedgerState.cardDefined,
      payload: payload,
    );
    state.apply(event);
  }

  /// Guarda a versão nova de [debt].
  Future<void> debt(Debt debt) => facts.append(
    newId('debt-fact'),
    DeviceFact.debtDefined,
    DebtCodec.encodeDebt(debt.stamped(facts.stampAfter(_debtStamp(debt.id)))),
  );

  DateTime? _debtStamp(String id) => _latest([
    for (final version in debtVersions)
      if (version.id == id) version.definedAt,
  ]);

  /// Todas as versões de dívidas, na ordem de chegada, com as apagadas.
  List<Debt> get debtVersions => [
    for (final fact in state.facts)
      if (fact.type == DeviceFact.debtDefined)
        DebtCodec.decodeDebt(fact.payload),
  ];

  /// Guarda [plan] inteiro, como a tela do plano faz.
  Future<void> plan(BudgetPlan plan) {
    final saved = plan.savedAt(facts.stampAfter(finances.plan.definedAt));
    return facts.append(
      'budget-${saved.definedAt!.toIso8601String()}',
      DeviceFact.budgetDefined,
      BudgetPlanCodec.encode(saved),
    );
  }

  /// Tira [itemId] do cadastro ou, com [isRestored], devolve (RN-350).
  Future<void> retire(
    RetiredKind kind,
    String itemId, {
    bool isRestored = false,
  }) => facts.keep(
    ItemRetired(
      kind: kind,
      itemId: itemId,
      isRestored: isRestored,
      definedAt: facts.stampAfter(_retiredStamp(kind, itemId)).toUtc(),
    ),
  );

  DateTime? _retiredStamp(RetiredKind kind, String itemId) => _latest([
    for (final fact in state.facts)
      if (fact.type == MoneyFactCodec.itemRetired)
        if (MoneyFactCodec.decode(fact.type, fact.payload)
            case ItemRetired(
              kind: final its,
              itemId: final id,
              :final definedAt,
            )
            when its == kind && id == itemId)
          definedAt,
  ]);

  static DateTime? _latest(Iterable<DateTime?> stamps) => stamps.nonNulls.fold(
    null,
    (last, at) => last == null || at.isAfter(last) ? at : last,
  );
}
