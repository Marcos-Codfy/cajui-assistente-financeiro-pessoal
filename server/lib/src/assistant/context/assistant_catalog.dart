import 'package:domain/domain.dart';
import 'package:server/src/assistant/coach_context.dart';
import 'package:server/src/assistant/context/balance_context.dart';
import 'package:server/src/assistant/context/card_context.dart';
import 'package:server/src/assistant/context/fixed_bill_context.dart';
import 'package:server/src/assistant/due_bills_listing.dart';
import 'package:server/src/assistant/payment_choice.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tracked_money.dart';
import 'package:server/src/ledger/household_facts.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// O cadastro que acompanha cada pergunta: tudo o que a Juju precisa para agir
/// na primeira chamada, com os ids que as ferramentas pedem (RN-1175).
///
/// Montar relê o livro inteiro. Por isso o último fica guardado e vale
/// enquanto nada mudou: nem o livro (o `ledgerSeq`), nem o dia.
final class AssistantCatalog {
  /// Cria o cadastro sobre [state] e [clock].
  new({required this.state, required this.clock});

  /// A projeção do livro.
  final LedgerState state;

  /// De onde vem o dia de hoje.
  final Clock clock;

  ({int seq, LocalDate day, Map<String, Object?> json})? _last;

  /// O cadastro de agora.
  Map<String, Object?> get now {
    final (seq, day) = (state.ledgerSeq, clock.today());
    if (_last case final last? when last.seq == seq && last.day == day) {
      return last.json;
    }
    final json = Map<String, Object?>.unmodifiable(_build(day));
    _last = (seq: seq, day: day, json: json);
    return json;
  }

  /// O que menos muda vem primeiro: o começo igual fica no cache da IA
  /// (RN-916).
  Map<String, Object?> _build(LocalDate today) {
    final finances = ServerFinances.of(state);
    final names = HouseholdFacts.namesIn(state);
    String clean(String text) =>
        PiiRedactor.redact(text, householdNames: names);
    return {
      'categorias': [
        for (final category in state.categories.values)
          {
            'id': category.id,
            'nome': category.name,
            'bloco': category.block.name,
          },
      ],
      'salarios': TrackedMoney.salaries(finances),
      'formas_de_pagamento': PaymentChoice.options,
      ...FixedBillContext.of(finances, clean: clean),
      'dividas': TrackedMoney.debts(finances, today),
      ...CoachContext.tracked(finances, today, householdNames: names),
      'cartoes': CardContext(finances, today, clean: clean).all(),
      ...BalanceContext.of(finances, today),
      ...DueBillsListing.inContext(state, today),
      ...CoachContext.now(finances, today, householdNames: names),
    };
  }
}
