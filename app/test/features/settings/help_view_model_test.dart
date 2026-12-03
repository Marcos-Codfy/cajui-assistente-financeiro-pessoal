import 'package:cajui/src/features/settings/presentation/help/help_state.dart';
import 'package:cajui/src/features/settings/presentation/help/help_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;

  HelpReady state() => container.read(helpViewModelProvider) as HelpReady;

  String textOf(String title) =>
      state().topics.singleWhere((topic) => topic.title == title).text;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(helpViewModelProvider, (_, _) {});
  });

  test('a ajuda já nasce pronta, com a introdução e os assuntos', () {
    expect(state().intro, isNotEmpty);
    expect(state().topics, isNotEmpty);
  });

  test('nenhum assunto aparece duas vezes nem fica sem explicação', () {
    final titles = state().topics.map((topic) => topic.title).toList();

    expect(titles.toSet(), hasLength(titles.length));
    expect(state().topics.every((topic) => topic.text.isNotEmpty), isTrue);
  });

  test('RN-111 · a ajuda diz que o vale nunca se soma ao dinheiro', () {
    expect(textOf('Vale alimentação'), contains('nunca se soma ao dinheiro'));
  });

  test('a ajuda diz que cartão é forma de pagamento, não despesa', () {
    expect(textOf('Cartão de crédito'), contains('não despesa'));
  });
}
