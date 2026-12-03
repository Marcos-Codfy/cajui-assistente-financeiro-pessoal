import 'package:cajui/src/features/receipts/presentation/read_text/read_text_state.dart';
import 'package:cajui/src/features/receipts/presentation/read_text/read_text_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um comprovante inventado, com um CPF de mentira no meio.
const _text =
    'PIX ENVIADO\n'
    'Para: Fulano de Tal\n'
    'CPF 123.456.789-00\n'
    r'Valor R$ 25,00';

void main() {
  late ProviderContainer container;

  ReadTextReady stateOf(ReadTextRequest request) {
    container.listen(readTextViewModelProvider(request), (_, _) {});
    return container.read(readTextViewModelProvider(request)) as ReadTextReady;
  }

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('RN-735 · o texto do comprovante é mostrado como foi lido', () {
    final state = stateOf((text: _text, proposal: null));

    expect(state.text, _text);
    expect(state.readable, contains('123.456.789-00'));
    expect(state.proposal, isNull);
  });

  test('RN-731 · o texto que sairia do aparelho não leva o CPF', () {
    final state = stateOf((text: _text, proposal: null));

    expect(state.redacted, isNot(contains('123.456.789-00')));
    expect(state.redacted, contains('[CPF]'));
    expect(state.redacted, contains('25,00'));
  });

  test('texto vazio não quebra a tela: as duas seções ficam vazias', () {
    final state = stateOf((text: '', proposal: null));

    expect(state.readable.trim(), isEmpty);
    expect(state.redacted.trim(), isEmpty);
  });
}
