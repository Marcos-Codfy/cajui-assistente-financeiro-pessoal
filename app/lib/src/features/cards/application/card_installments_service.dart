import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os dados de uma compra parcelada que já vinha no cartão.
typedef CardInstallmentDraft = ({
  Debt? replacing,
  String description,
  int amountCents,
  int total,
  int nextNumber,
});

/// O parcelamento que começou antes do app (RN-351): a pessoa diz qual
/// parcela vem na próxima fatura, e o calendário sai daí.
class CardInstallmentsService {
  /// Usa os cadastros por [ref].
  const new(this.ref);

  /// Acesso às portas.
  final Ref ref;

  /// Como o [draft] fica no [card], sem gravar.
  Result<Debt> preview(CreditCard card, CardInstallmentDraft draft) =>
      _build(card, draft, id: 'previa');

  /// Cadastra ou corrige a parcela. A recusa do domínio volta, e nada grava.
  Future<Result<Debt>> define(
    CreditCard card,
    CardInstallmentDraft draft,
  ) async {
    final result = _build(
      card,
      draft,
      id: draft.replacing?.id ?? 'debt-${ref.read(newIdProvider)()}',
    );
    if (result.valueOrNull case final debt?) {
      await ref.read(debtsServiceProvider).save(debt);
    }
    return result;
  }

  Result<Debt> _build(
    CreditCard card,
    CardInstallmentDraft draft, {
    required String id,
  }) => CardInstallmentInProgress.create(
    id: id,
    card: card,
    description: draft.description.trim(),
    amount: Money.fromCents(draft.amountCents),
    total: draft.total,
    nextNumber: draft.nextNumber,
    today: ref.read(clockProvider).today(),
  );
}

/// O caso de uso das parcelas de cartão em andamento.
final cardInstallmentsProvider = Provider<CardInstallmentsService>(
  CardInstallmentsService.new,
);
