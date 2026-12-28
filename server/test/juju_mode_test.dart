import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/mode_house.dart';
import 'support/registry_house.dart';

const _simple = 'quantos cartões eu tenho?';
const _analysis = 'como estou esse mês?';

void main() {
  group('RN-1209 · os modos fixos', () {
    test(
      'sem a escolha, como no app de antes: Pro na escrita, Flash na voz',
      () async {
        final (_, _, written) = await askedIn([modelText('Ok.')], 'oi');
        final (_, _, spoken) = await askedIn(
          [modelText('Ok.')],
          _analysis,
          voice: true,
        );
        expect(written, [false]);
        expect(spoken, [true]);
      },
    );

    test('Flash e Pro valem para toda pergunta, na escrita e na voz', () async {
      for (final voice in [false, true]) {
        for (final question in [_simple, _analysis]) {
          final (_, _, flash) = await askedIn(
            [modelText('Ok.')],
            question,
            mode: JujuMode.flash,
            voice: voice,
          );
          final (_, _, pro) = await askedIn(
            [modelText('Ok.')],
            question,
            mode: JujuMode.pro,
            voice: voice,
          );
          expect(flash, [true], reason: '$question, voz: $voice');
          expect(pro, [false], reason: '$question, voz: $voice');
        }
      }
    });

    test('no Flash, a resposta refeita continua no Flash', () async {
      final (_, _, quick) = await askedIn(
        [modelText(r'Você tem R$ 987,65.'), modelText('Você tem um cartão.')],
        _simple,
        mode: JujuMode.flash,
      );
      expect(quick, [true, true]);
    });

    test('o modo escrito errado vale como não ter escolha', () {
      expect(JujuMode.parse('padrao'), isNull);
      expect(JujuMode.parse(null), isNull);
    });
  });

  group('RN-1210 · o Inteligente', () {
    test(
      'a tarefa fica no Flash; análise e configuração começam no Pro',
      () async {
        final (_, _, simple) = await askedIn(
          [modelText('Um.')],
          _simple,
          mode: JujuMode.smart,
        );
        final (_, _, analysis) = await askedIn(
          [modelText('Está bem.')],
          _analysis,
          mode: JujuMode.smart,
        );
        final (_, _, setup) = await askedIn(
          [modelText('Qual o limite?')],
          'cadastra o cartão Arara, fecha 3 e vence 10',
          mode: JujuMode.smart,
        );
        expect(simple, [true]);
        expect(analysis, [false]);
        expect(setup, [false]);
      },
    );

    test('a Juju pede a troca: o Pro recebe a conversa como estava, sem o '
        'pedido e sem poder pedir de novo', () async {
      final (house, body, quick) = await askedIn(
        [jujuCall('pensar_melhor', {}), modelText('Quite a dívida antes.')],
        _simple,
        mode: JujuMode.smart,
      );
      expect(quick, [true, false]);
      expect(body['text'], 'Quite a dívida antes.');
      final [first, second] = house.client.conversations;
      expect(second.length, first.length);
      Iterable<String> offered(int call) =>
          house.client.offered[call].map((tool) => tool.name);
      expect(offered(0), contains('pensar_melhor'));
      expect(offered(1), isNot(contains('pensar_melhor')));
    });

    test('o que veio junto do pedido de troca não é gravado', () async {
      final house = await RegistryHouse.open([
        const ChatReply(
          content: '',
          toolCalls: [
            ToolCall(
              id: 'a',
              name: 'lancar_despesa',
              arguments: {'valor_centavos': 4500, 'categoria_id': 'groceries'},
            ),
            ToolCall(id: 'b', name: 'pensar_melhor', arguments: {}),
          ],
          promptTokens: 900,
          completionTokens: 30,
        ),
        modelText('Certo.'),
      ]);
      final before = house.written;
      final body = await house.say(_simple, mode: JujuMode.smart);
      expect(house.written, before);
      expect(body['actions'], isEmpty);
    });

    test('ler o relatório e o "posso comprar" fica com o Pro', () async {
      for (final (tool, args) in [
        ('relatorio', <String, Object?>{}),
        ('posso_comprar', <String, Object?>{'valor_centavos': 30000}),
        ('montar_relatorio', <String, Object?>{}),
      ]) {
        final (_, _, quick) = await askedIn(
          [jujuCall(tool, args), modelText('Dá, com folga.')],
          _simple,
          mode: JujuMode.smart,
        );
        expect(quick, [true, false], reason: tool);
      }
    });

    test('a resposta com valor sem origem é refeita pelo Pro', () async {
      final (_, body, quick) = await askedIn(
        [modelText(r'Você tem R$ 987,65.'), modelText('Você tem um cartão.')],
        _simple,
        mode: JujuMode.smart,
      );
      expect(quick, [true, false]);
      expect(body['text'], 'Você tem um cartão.');
    });

    test('o Pro responde do zero, e ainda pode corrigir a si mesmo', () async {
      final (house, body, quick) = await askedIn(
        [
          modelText(r'Você tem R$ 987,65.'),
          modelText(r'Você tem R$ 876,54.'),
          modelText('Você tem um cartão.'),
        ],
        _simple,
        mode: JujuMode.smart,
      );
      expect(quick, [true, false, false]);
      expect(body['text'], 'Você tem um cartão.');
      final [first, second, third] = house.client.conversations;
      expect(second.length, first.length);
      expect(third.last.content, contains('876,54'));
    });

    test(
      'com algo já gravado, só a frase é refeita, e ainda no Flash',
      () async {
        final (_, body, quick) = await askedIn(
          [
            jujuCall('lancar_despesa', {
              'descricao': 'Mercado',
              'valor_centavos': 4500,
              'categoria_id': 'groceries',
              'forma': 'pix',
            }),
            modelText(r'Sobram R$ 987,65.'),
            modelText('Está lançado.'),
          ],
          'gastei 45 no mercado no pix',
          mode: JujuMode.smart,
        );
        expect(quick, [true, true, true]);
        expect(body['modelo'], 'flash');
        expect(body['actions'], hasLength(1));
      },
    );

    test('Pro lotado: o Flash responde, e não pede a troca de novo', () async {
      const busy = ChatUnavailable(status: 429);
      final house = await RegistryHouse.open(
        [
          jujuCall('pensar_melhor', {}),
          modelText('Não chega.'),
          modelText('Adiante a dívida.'),
        ],
        failures: {1: busy},
      );
      final body = await house.say(_simple, mode: JujuMode.smart);
      expect(body['text'], 'Adiante a dívida.');
      expect(body['modelo'], 'flash');
      expect(
        house.client.offered.last.map((tool) => tool.name),
        isNot(contains('pensar_melhor')),
      );
    });

    test('pedido recusado e modo fixo não trocam: o erro aparece', () async {
      for (final (mode, status) in [
        (JujuMode.smart, 402),
        (JujuMode.pro, 429),
      ]) {
        final house = await RegistryHouse.open(
          [modelText('Não chega.')],
          failures: {0: ChatUnavailable(status: status)},
        );
        await expectLater(
          house.say(_analysis, mode: mode),
          throwsStateError,
          reason: '$mode',
        );
        expect(house.client.conversations, hasLength(1));
      }
    });

    test('uma recusa de ferramenta é comum; duas chamam o Pro', () async {
      final wrong = jujuCall('cancelar_lancamento', {'id': 'nao-existe'});
      final (_, _, quick) = await askedIn(
        [wrong, wrong, modelText('Não achei esse lançamento.')],
        _simple,
        mode: JujuMode.smart,
      );
      expect(quick, [true, true, false]);
    });

    test('a continuação de uma análise segue no Pro; lançar um gasto depois '
        'dela, não', () async {
      final house = await RegistryHouse.open([modelText('Está bem.')]);
      await house.say(_analysis, mode: JujuMode.smart);
      await house.say('e se eu esperar?', mode: JujuMode.smart);
      expect(house.client.quickModes, isEmpty);
      await house.say('e gastei 20 de lanche', mode: JujuMode.smart);
      expect(house.client.quickModes, [true]);
    });

    test('só o Inteligente oferece o pedido de troca', () async {
      for (final mode in [null, JujuMode.flash]) {
        final (house, _, _) = await askedIn(
          [modelText('Ok.')],
          _simple,
          mode: mode,
          voice: true,
        );
        expect(
          house.client.offered.single.map((tool) => tool.name),
          isNot(contains('pensar_melhor')),
          reason: '$mode',
        );
      }
    });
  });
}
