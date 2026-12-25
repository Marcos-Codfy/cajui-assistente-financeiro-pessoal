import 'package:cajui/src/features/coach/application/heads_up_words.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

HeadsUp _bill(String name, int day) => HeadsUp(
  HeadsUpKind.billDue,
  id: name,
  name: name,
  amount: const Money.fromCents(10000),
  on: LocalDate(2026, 9, day),
);

HeadsUp _several(List<HeadsUp> bills) => HeadsUp(
  HeadsUpKind.billDue,
  id: bills.first.id,
  name: bills.first.name,
  amount: Money.fromCents(10000 * bills.length),
  on: bills.first.on,
  others: bills.sublist(1),
);

void main() {
  final today = LocalDate(2026, 9, 12);
  String what(List<HeadsUp> bills) => HeadsUpWords.what(_several(bills), today);

  group('RN-1208 · várias contas num aviso só', () {
    test('todas vencidas: diz os nomes e o total', () {
      final late = [_bill('Luz', 10), _bill('Água', 11)];

      expect(what(late), '2 contas venceram: Luz e Água.');
      expect(
        BrlSpaces.plain(HeadsUpWords.meaning(_several(late), today)),
        r'São R$ 200,00. Se já pagou, é só marcar.',
      );
    });

    test('uma delas ainda no prazo: não se diz que venceu', () {
      expect(
        what([_bill('Luz', 10), _bill('Água', 13)]),
        '2 contas para pagar até amanhã: Luz e Água.',
      );
    });

    test('três cabem pelo nome; da quarta em diante, conta-se', () {
      final bills = [
        for (final name in ['Luz', 'Água', 'Gás', 'Aluguel']) _bill(name, 10),
      ];

      expect(
        what(bills.take(3).toList()),
        '3 contas venceram: Luz, Água e Gás.',
      );
      expect(what(bills), '4 contas venceram: Luz, Água e mais 2.');
    });
  });
}

/// O real sai com espaço que não quebra a linha.
extension BrlSpaces on String {
  /// O texto com espaços comuns.
  static String plain(String text) => text.replaceAll('\u00a0', ' ');
}
