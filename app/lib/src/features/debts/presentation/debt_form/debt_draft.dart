import 'package:cajui/src/features/debts/presentation/shared/debt_kind_label.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

/// Os dados que a tela de cadastro reúne sobre a dívida.
@immutable
final class DebtDraft {
  /// Cria o rascunho com estes dados.
  const new({
    this.replacing,
    this.creditor = '',
    this.kind = DebtKind.loan,
    this.amountCents = 0,
    this.balanceCents = 0,
    this.totalInstallments = 12,
    this.paidInstallments = 0,
    this.dueDay = 10,
    this.nextIsThisMonth,
    this.note = '',
  });

  /// O rascunho aberto com os dados de [progress], para corrigir em [today].
  factory correcting(DebtProgress progress, LocalDate today) {
    final debt = progress.debt;
    return DebtDraft(
      replacing: debt,
      creditor: debt.creditor,
      kind: debt.kind,
      amountCents: debt.installmentAmount.cents,
      balanceCents: progress.left.cents,
      // A de saldo pode não ter parcela nenhuma, e o contador começa em uma.
      totalInstallments: progress.isCountable ? debt.totalInstallments : 1,
      paidInstallments: progress.isCountable ? progress.paid : 0,
      dueDay: debt.dueDay,
      nextIsThisMonth: NextInstallment.isThisMonth(progress, today),
      note: debt.note ?? '',
    );
  }

  /// A dívida que está sendo corrigida; nulo num cadastro novo.
  final Debt? replacing;

  /// Para quem se deve.
  final String creditor;

  /// O tipo.
  final DebtKind kind;

  /// O valor de cada parcela, ou o que se paga por mês.
  final int amountCents;

  /// Quanto ainda se deve, na dívida de saldo.
  final int balanceCents;

  /// Quantas parcelas ao todo.
  final int totalInstallments;

  /// Quantas já foram pagas.
  final int paidInstallments;

  /// O dia do vencimento.
  final int dueDay;

  /// Se a próxima vence neste mês. Nulo até a pessoa dizer: vale o que o dia
  /// do vencimento indica.
  final bool? nextIsThisMonth;

  /// A observação.
  final String note;

  /// Se a dívida se mede pelo saldo, e não por parcelas (RN-1002).
  bool get isByBalance => DebtKindLabel.isByBalance(kind);

  /// Se já dá para guardar.
  bool get isComplete =>
      creditor.trim().isNotEmpty &&
      (isByBalance ? balanceCents > 0 : amountCents > 0);

  /// A observação sem as pontas, ou nulo quando não há.
  String? get cleanNote => note.trim().isEmpty ? null : note.trim();

  /// O mesmo rascunho com o que mudou. Menos parcelas ao todo leva junto as
  /// já pagas, que nunca passam do total.
  DebtDraft copyWith({
    String? creditor,
    DebtKind? kind,
    int? amountCents,
    int? balanceCents,
    int? totalInstallments,
    int? paidInstallments,
    int? dueDay,
    bool? nextIsThisMonth,
    String? note,
  }) {
    final total = totalInstallments ?? this.totalInstallments;
    final paid = paidInstallments ?? this.paidInstallments;
    return DebtDraft(
      replacing: replacing,
      creditor: creditor ?? this.creditor,
      kind: kind ?? this.kind,
      amountCents: amountCents ?? this.amountCents,
      balanceCents: balanceCents ?? this.balanceCents,
      totalInstallments: total,
      paidInstallments: totalInstallments != null && paid > total
          ? total
          : paid,
      dueDay: dueDay ?? this.dueDay,
      nextIsThisMonth: nextIsThisMonth ?? this.nextIsThisMonth,
      note: note ?? this.note,
    );
  }
}
