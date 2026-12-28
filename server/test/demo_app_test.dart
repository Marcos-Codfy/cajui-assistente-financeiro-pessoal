import 'package:api_contract/api_contract.dart';
import 'package:server/src/demo/demo_chat_client.dart';
import 'package:test/test.dart';

import 'support/registry_house.dart';

/// A Juju de demonstração opera o app com as mesmas ferramentas da de
/// verdade (RN-1200).
void main() {
  Future<Map<String, Object?>> say(String phrase, {bool draws = true}) async {
    final house = await RegistryHouse.open(const [], demo: DemoChatClient());
    return await house.say(phrase, draws: draws);
  }

  Map<String, Object?>? piece(Map<String, Object?> body) =>
      (body['pecas'] as List?)?.firstOrNull as Map<String, Object?>?;

  final asks = <String, Map<String, Object?>>{
    'o que falta pagar?': {'tipo': 'contas'},
    'me mostra as contas do mês': {'tipo': 'contas'},
    'deixa o app no modo escuro': {
      'tipo': 'ajuste',
      'ajuste': 'tema',
      'valor': 'escuro',
    },
    'desliga o som': {'tipo': 'ajuste', 'ajuste': 'sons', 'valor': 'desligado'},
    'abre as metas': {'tipo': 'tela', 'tela': 'metas'},
    'me mostra os lançamentos': {'tipo': 'tela', 'tela': 'lancamentos'},
  };
  for (final MapEntry(key: phrase, value: expected) in asks.entries) {
    test('RN-1200 · "$phrase"', () async {
      final got = piece(await say(phrase));
      expect(got, isNotNull);
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(got![key], value);
      }
    });
  }

  test('RN-1209 · o modelo trocado é o da conversa em uso, ou o que a pessoa '
      'disse', () async {
    Future<Object?> changed(String phrase, {required bool voice}) async {
      final house = await RegistryHouse.open(const [], demo: DemoChatClient());
      final body = await house.say(
        phrase,
        draws: true,
        mode: JujuMode.smart,
        voice: voice,
      );
      return piece(body)?['ajuste'];
    }

    expect(await changed('usa o modo pro', voice: false), 'modelo_do_chat');
    expect(await changed('usa o modo pro', voice: true), 'modelo_da_voz');
    expect(
      await changed('usa o modo flash na voz', voice: false),
      'modelo_da_voz',
    );
    expect(
      await changed('usa o modo inteligente no chat', voice: true),
      'modelo_do_chat',
    );
  });

  test('RN-1205 · o relatório vem com a leitura, e o app desenha', () async {
    final body = await say('me faz o relatório do mês');
    expect(piece(body)!['tipo'], 'relatorio');
    expect(body['text'], isNotEmpty);
  });

  test('sem saber desenhar, a frase continua respondida em texto', () async {
    final body = await say('o que falta pagar?', draws: false);
    expect(piece(body), isNull);
    expect(body['text'], isNotEmpty);
  });

  test('RN-1202 · só com o nome, a ficha pergunta os dias', () async {
    final body = await say('cadastra o cartão Arara');
    final form = (body['propostas']! as List).single as Map;
    expect(form['faltando'], ['dia_fechamento', 'dia_vencimento']);
  });

  test('RN-1204 · dois cartões numa frase viram duas fichas', () async {
    final body = await say(
      'cadastra os cartões Arara fecha 3 e vence 10 e Jabuti',
    );
    final forms = (body['propostas']! as List).cast<Map<String, Object?>>();
    expect(forms, hasLength(2));
    expect(forms.first['faltando'], isEmpty);
    expect(forms.last['faltando'], hasLength(2));
  });

  test('gasto com palavra de tela continua sendo gasto', () async {
    final body = await say('gastei 30 no mercado com o vale');
    expect(piece(body), isNull);
  });
}
