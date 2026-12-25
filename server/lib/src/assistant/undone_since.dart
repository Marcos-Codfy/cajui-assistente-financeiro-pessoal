import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/plain_money.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/talk_turn.dart';
import 'package:server/src/ledger/household_facts.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// O que a Juju gravou nesta conversa e já não vale (RN-1178).
///
/// O histórico guarda "Guardei o cartão" e não fica sabendo do Desfazer, que
/// acontece na tela: sem este aviso, ela seguia contando com o cartão
/// (24/12/2026). Sai do livro, e não de um recado do app, e por isso vale
/// também para o que foi apagado em outra tela ou no outro celular.
final class UndoneSince {
  /// Cria a conferência sobre [state].
  const new(this.state);

  /// A projeção do livro.
  final LedgerState state;

  /// O que falta contar à IA depois da conversa [window]; vazio quando tudo o
  /// que ela gravou continua como ela disse.
  ///
  /// Vai como conversa, uma fala da pessoa e a resposta, e não como instrução:
  /// na prova com a IA de verdade, ela seguia a própria fala de antes ("o
  /// cartão está cadastrado") e passava por cima do aviso do sistema.
  List<ChatMessage> told(List<TalkTurn> window) {
    final actions = [for (final turn in window) ...turn.actions];
    if (actions.isEmpty) return const [];
    final finances = ServerFinances.of(state);
    final gone = _described(actions.where((each) => _isGone(each, finances)));
    final back = _described(actions.where((each) => _isBack(each, finances)));
    return [
      if (gone.isNotEmpty) ...[
        ChatMessage.user('Desfiz ou apaguei no app: ${jsonEncode(gone)}'),
        ChatMessage.assistant(
          'Certo. Já não existe no app, e não conto mais com: '
          '${_namesOf(gone)}.',
        ),
      ],
      if (back.isNotEmpty) ...[
        ChatMessage.user('Devolvi ao cadastro: ${jsonEncode(back)}'),
        ChatMessage.assistant(
          'Certo. Voltou ao cadastro e está valendo: ${_namesOf(back)}.',
        ),
      ],
    ];
  }

  /// Os nomes de [items], para a resposta citar cada um: dizer só "isso" não
  /// bastava ao modelo rápido da voz.
  static String _namesOf(List<Map<String, Object?>> items) =>
      [for (final item in items) item['o_que']].join(', ');

  /// Se o que [action] gravou saiu do livro.
  bool _isGone(AssistantAction action, Finances finances) {
    final (id, money) = (action.id, finances.money);
    return switch (action.kind) {
      'recorded' ||
      'paidDown' ||
      'corrected' ||
      'linked' => state.entryOf(id) == null,
      'income' => !state.receipts.containsKey(id),
      'settled' => !money.settlements.any((each) => each.id == id),
      // Desfazer o guardado é um depósito contrário, com este id no app.
      'saved' => money.deposits.any((each) => each.id == 'undo-$id'),
      'goal' => money.goals.any((each) => each.id == id && each.isClosed),
      'note' => !money.openNotes.any((each) => each.id == id),
      _ => _saved.contains(action.kind) && !_isRegistered(id, finances),
    };
  }

  /// Se o que [action] apagou do cadastro está lá de novo.
  static bool _isBack(AssistantAction action, Finances finances) =>
      _removed.contains(action.kind) && _isRegistered(action.id, finances);

  static const _saved = {
    'cardSaved', 'cardCorrected', 'debtSaved', 'debtCorrected', //
    'installmentSaved', 'installmentCorrected', 'billSaved', 'billCorrected',
  };

  static const _removed = {
    'cardRemoved', 'debtRemoved', 'installmentRemoved', 'billRemoved', //
  };

  /// Se [id] é de um cartão, dívida, parcela ou conta fixa em uso.
  static bool _isRegistered(String id, Finances finances) =>
      finances.money.cards.any((card) => card.id == id) ||
      finances.debts.any((debt) => debt.id == id) ||
      finances.plan.lines.any((line) => line.id == id);

  /// Cada item uma vez, na última forma em que apareceu. O id e o valor
  /// separam dois gastos de mesmo nome, e os nomes da casa não saem daqui.
  List<Map<String, Object?>> _described(Iterable<AssistantAction> actions) {
    final names = HouseholdFacts.namesIn(state);
    return [
      for (final action in {for (final each in actions) each.id: each}.values)
        {
          'id': action.id,
          'o_que': PiiRedactor.redact(action.label, householdNames: names),
          if (action.amountCents > 0)
            'valor': PlainMoney.of(Money.fromCents(action.amountCents)),
        },
    ];
  }
}
