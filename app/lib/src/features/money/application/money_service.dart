import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/entry_draft.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os casos de uso do saldo real (ADR-034): informar quanto há no banco,
/// dizer que pagou uma conta e desfazer.
///
/// Pagar é sempre a mesma ideia: o dinheiro sai por um lançamento, e um fato
/// diz qual conta deixou de estar em aberto. Só a fatura é diferente, porque
/// as compras dela já foram lançadas uma a uma.
class MoneyService {
  /// Cria os casos de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o livro, o relógio e o gerador de identificador.
  final Ref ref;

  static const _debtCategory = 'debt-installment';
  static const _titheCategory = 'fixed-other';

  LedgerController get _ledger => ref.read(ledgerProvider.notifier);

  /// Guarda [amount] como o saldo de agora (RN-1131). O que já está lançado
  /// hoje conta como incluído nele.
  Future<void> informBalance(Money amount) => _ledger.appendFrom((book) {
    final today = ref.read(clockProvider).today();
    return MoneyFactKept(
      BalanceInformed(
        BalanceAnchor(
          amount: amount,
          on: today,
          covered: BookFinances.of(book).movementsOn(today),
          definedAt: _nextStamp(book.money.anchor?.definedAt),
        ),
      ),
    );
  });

  /// Paga [item] com [amount], saindo de [method] no dia [on] (RN-1133).
  /// A recusa de uma regra volta como falha, e nada é gravado.
  Future<Result<void>> pay(
    Obligation item, {
    required Money amount,
    required PaymentMethod method,
    required LocalDate on,
  }) async {
    final book = await ref.read(ledgerProvider.future);
    if (item.kind == ObligationKind.statement) {
      await _ledger.settleStatement(
        card: book.cardOf(item.id)!,
        dueMonth: item.month,
        amount: amount,
        on: on,
      );
      return const Ok(null);
    }
    final result = await _ledger.record(
      EntryDraft(
        amountCents: amount.cents,
        description: item.name,
        category: book.categoryOf(_categoryOf(item, book)),
        method: method,
        occurredOn: on,
      ),
    );
    final entry = result.valueOrNull;
    if (entry == null) return Err(result.failureOrNull!);
    await _link(item, entry.id, isOwn: true);
    return const Ok(null);
  }

  /// Diz que o lançamento [entryId], que já existia, é o pagamento de [item]
  /// (RN-1135). Nada é lançado de novo.
  Future<void> confirm(Obligation item, String entryId) =>
      _link(item, entryId, isOwn: false);

  /// Se há um pagamento de [item] que dá para desfazer. A parcela que a
  /// pessoa contou como paga no cadastro da dívida não tem.
  static bool canUndo(Obligation item, LedgerBook book) =>
      _linksOf(item, book).isNotEmpty || _settlementsOf(item, book).isNotEmpty;

  /// Desfaz o pagamento de [item]: a conta volta a estar em aberto, e o
  /// dinheiro volta ao saldo se o lançamento nasceu do "Paguei".
  Future<void> undo(Obligation item) async {
    final book = await ref.read(ledgerProvider.future);
    for (final settlement in _settlementsOf(item, book)) {
      await _ledger.append(MoneyFactKept(SettlementUndone(settlement.id)));
    }
    for (final payment in _linksOf(item, book)) {
      await _ledger.append(
        MoneyFactKept(
          BillLinked(
            payment,
            isUndone: true,
            definedAt: _nextStamp(_linkedAt(book, payment.entryId)),
          ),
        ),
      );
      if (payment.isOwn) {
        await _ledger.cancel(payment.entryId, reason: 'Pagamento desfeito');
      }
    }
  }

  Future<void> _link(Obligation item, String entryId, {required bool isOwn}) =>
      _ledger.appendFrom(
        (book) => MoneyFactKept(
          BillLinked(
            BillPayment(
              billId: item.id,
              month: item.month,
              entryId: entryId,
              isOwn: isOwn,
            ),
            definedAt: _nextStamp(_linkedAt(book, entryId)),
          ),
        ),
      );

  static String _categoryOf(Obligation item, LedgerBook book) =>
      switch (item.kind) {
        ObligationKind.debt => _debtCategory,
        ObligationKind.tithe => _titheCategory,
        ObligationKind.bill || ObligationKind.statement =>
          BookFinances.of(book)
                  .planFor(item.month)
                  .lines
                  .where((line) => line.id == item.id)
                  .firstOrNull
                  ?.categoryId ??
              _titheCategory,
      };

  static Iterable<BillPayment> _linksOf(Obligation item, LedgerBook book) =>
      item.kind == ObligationKind.statement
      ? const []
      : book.money.billPayments.where(
          (p) =>
              p.billId == item.id &&
              p.month == item.month &&
              book.entryOf(p.entryId) != null,
        );

  static Iterable<Settlement> _settlementsOf(
    Obligation item,
    LedgerBook book,
  ) => item.kind != ObligationKind.statement
      ? const []
      : book.money.settlements.where(
          (s) => s.cardId == item.id && s.dueMonth == item.month,
        );

  static DateTime? _linkedAt(LedgerBook book, String entryId) {
    DateTime? newest;
    for (final event in book.facts) {
      if (event
          case MoneyFactKept(fact: BillLinked(:final payment, :final definedAt))
          when payment.entryId == entryId) {
        if (newest == null || definedAt.isAfter(newest)) newest = definedAt;
      }
    }
    return newest;
  }

  /// Agora, ou logo depois de [known] quando o relógio daqui está atrás
  /// (ADR-024): quem muda depois de ver a mudança do outro vence.
  DateTime _nextStamp(DateTime? known) {
    final now = ref.read(clockProvider).now();
    return known == null || now.isAfter(known)
        ? now
        : known.add(const Duration(milliseconds: 1));
  }
}

/// Os casos de uso do saldo real.
final moneyServiceProvider = Provider<MoneyService>(MoneyService.new);
