import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_knowledge.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _home = Finances(
  categories: const {},
  plans: [
    BudgetPlan(
      definedAt: DateTime.utc(2026, 9),
      lines: [
        BudgetLine.create(
          id: 'luz',
          name: 'Luz',
          amount: const Money.fromCents(18000),
          group: LineGroup.fixedBill,
          categoryId: 'utilities',
          dueDay: 22,
        ).valueOrNull!,
      ],
    ),
  ],
);

AssistantAnswered _answer(String question, {required bool aloud}) {
  final day = LocalDate(2026, 9, 20);
  final container = ProviderContainer(
    overrides: [
      todayProvider.overrideWithBuild((_, _) => day),
      financesProvider.overrideWithValue(_home),
    ],
  );
  addTearDown(container.dispose);
  final reply = container
      .read(assistantKnowledgeProvider)
      .answer(question, aloud: aloud);
  return reply! as AssistantAnswered;
}

void main() {
  group('RN-1201 · o que falta pagar', () {
    test('na tela o valor fica só no cartão, que baixa a cada pagamento', () {
      final reply = _answer('O que falta pagar?', aloud: false);

      expect(reply.text, isNot(contains(r'R$')));
      expect(reply.pieces, contains(isA<BillsPiece>()));
    });

    test('em voz alta ela diz quanto e quais', () {
      final reply = _answer('O que falta pagar?', aloud: true);

      expect(reply.text, allOf(contains('180,00'), contains('Luz')));
    });

    test('pergunta sem cartão mantém o valor no texto', () {
      expect(_answer('Qual o saldo?', aloud: false).text, contains(r'R$'));
    });
  });
}
