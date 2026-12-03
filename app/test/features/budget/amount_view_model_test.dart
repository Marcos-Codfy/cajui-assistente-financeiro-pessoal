import 'package:cajui/src/features/budget/presentation/amount/amount_state.dart';
import 'package:cajui/src/features/budget/presentation/amount/amount_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(overrides: testOverrides());
    addTearDown(container.dispose);
  });

  int centsOf(int initial) =>
      switch (container.read(amountViewModelProvider(initial))) {
        AmountEditing(:final cents) => cents,
      };

  test('parte do valor já cadastrado: guardar sem mexer devolve o mesmo', () {
    container.listen(amountViewModelProvider(50000), (_, _) {});

    expect(centsOf(50000), 50000);
  });

  test('o valor digitado é o que a tela devolve', () {
    final provider = amountViewModelProvider(50000);
    container.listen(provider, (_, _) {});

    container.read(provider.notifier).change(65000);

    expect(centsOf(50000), 65000);
  });

  test('valor negativo nunca é devolvido: vira zero', () {
    final provider = amountViewModelProvider(0);
    container.listen(provider, (_, _) {});

    container.read(provider.notifier).change(-100);

    expect(centsOf(0), 0);
  });

  test('cada abertura parte do valor cadastrado: o digitado antes some ao '
      'fechar', () async {
    final provider = amountViewModelProvider(50000);
    final open = container.listen(provider, (_, _) {});
    container.read(provider.notifier).change(1);
    open.close();
    await container.pump();
    container.listen(provider, (_, _) {});

    expect(centsOf(50000), 50000);
  });
}
