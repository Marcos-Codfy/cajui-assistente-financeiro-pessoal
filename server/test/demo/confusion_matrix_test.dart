import 'package:server/src/demo/demo_intent.dart';
import 'package:test/test.dart';

import 'eval/confusion_matrix.dart';

void main() {
  group('matriz de confusão', () {
    test('precisão, revocação e F1 batem com a conta feita à mão', () {
      // 3 gastos: 2 lidos certo, 1 lido como entrada. 1 entrada lida certo.
      final matrix = ConfusionMatrix()
        ..add(DemoIntent.expense, DemoIntent.expense)
        ..add(DemoIntent.expense, DemoIntent.expense)
        ..add(DemoIntent.expense, DemoIntent.income)
        ..add(DemoIntent.income, DemoIntent.income);

      expect(matrix.accuracy, 0.75);
      expect(matrix.precision(DemoIntent.expense), 1);
      expect(matrix.recall(DemoIntent.expense), closeTo(2 / 3, 1e-9));
      expect(matrix.precision(DemoIntent.income), 0.5);
      expect(matrix.recall(DemoIntent.income), 1);
      // F1 do gasto 0,8; da entrada 2/3; média 0,7333.
      expect(matrix.macroF1, closeTo((0.8 + 2 / 3) / 2, 1e-9));
    });

    test('pedido sem frase fica fora da média, mas conta como erro', () {
      final matrix = ConfusionMatrix()
        ..add(DemoIntent.help, DemoIntent.unknown);

      expect(matrix.present, [DemoIntent.help]);
      expect(matrix.macroF1, 0);
      expect(matrix.precision(DemoIntent.unknown), 0);
    });

    test('matriz vazia não divide por zero', () {
      final matrix = ConfusionMatrix();

      expect(matrix.accuracy, 0);
      expect(matrix.macroF1, 0);
      expect(matrix.render(), contains('matriz'));
    });
  });
}
