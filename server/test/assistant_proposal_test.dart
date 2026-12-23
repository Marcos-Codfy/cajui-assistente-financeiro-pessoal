import 'package:server/src/assistant/proposal/proposal_desk.dart';
import 'package:server/src/auth/session_scope.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

const Map<String, Object?> _jabuti = {
  'nome': 'Jabuti',
  'dia_fechamento': 25,
  'dia_vencimento': 5,
};

void main() {
  group('RN-1170 · cadastrar espera o sim', () {
    test('a ferramenta não grava: a resposta traz a proposta e termina numa '
        'pergunta', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
      ]);
      final before = house.written;

      final body = await house.say('cadastra o Jabuti, fecha 25 e vence 5');

      expect(house.written, before);
      expect(body['actions'], isEmpty);
      expect(body['text'], endsWith('Posso guardar?'));
      final proposal = body['proposta']! as Map;
      expect(proposal.keys, {'id', 'titulo', 'linhas', 'acao'});
      expect(proposal['acao'], 'guardar');
      expect(
        proposal['linhas'],
        contains(equals({'rotulo': 'Fechamento', 'valor': 'dia 25'})),
      );
      // Uma chamada só: a pergunta quem escreve é o servidor.
      expect(house.client.conversations, hasLength(1));
    });

    test('o sim grava sem chamar a IA, e só então diz que guardou '
        '(RN-1157)', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
      ]);
      await house.say('cadastra o Jabuti');

      final body = await house.say('sim');

      expect(body['text'], 'Guardei o cartão Jabuti.');
      expect(body.containsKey('proposta'), isFalse);
      expect(
        (body['actions']! as List).single,
        containsPair('kind', 'cardSaved'),
      );
      expect(house.cards.map((card) => card.name), contains('Jabuti'));
      expect(house.client.conversations, hasLength(1));
    });

    test('RN-1172 · dois sins, em seguida ou ao mesmo tempo, gravam uma vez '
        'só', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
      ]);
      await house.say('cadastra o Jabuti');
      final before = house.written;

      final both = await Future.wait([house.say('sim'), house.say('sim')]);
      final third = await house.say('pode');

      expect(house.written, before + 1);
      expect(
        [...both, third].expand((body) => body['actions']! as List),
        hasLength(1),
      );
      expect(third['text'], contains('já foi feito'));
      expect(house.client.conversations, hasLength(1));
    });

    test('o não descarta, e um sim depois dele não grava', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
        jujuText('O que você quer fazer?'),
      ]);
      await house.say('cadastra o Jabuti');
      final before = house.written;

      expect((await house.say('não'))['text'], contains('Nada foi gravado'));
      await house.say('sim');

      expect(house.written, before);
    });

    test(
      'a proposta vence em dez minutos, e o sim atrasado não grava',
      () async {
        var now = DateTime.utc(2026, 9, 20, 12);
        final house = await RegistryHouse.open([
          ask('cadastrar_cartao', _jabuti),
        ], desk: ProposalDesk(now: () => now));
        await house.say('cadastra o Jabuti');
        final before = house.written;
        now = now.add(const Duration(minutes: 10));

        final body = await house.say('sim');

        expect(body['text'], contains('venceu'));
        expect(house.written, before);
      },
    );

    test('"sim, mas vence dia 7" vai para a IA com a proposta aberta, e a '
        'proposta corrigida substitui a primeira', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
        ask('cadastrar_cartao', {..._jabuti, 'dia_vencimento': 7}),
      ]);
      await house.say('cadastra o Jabuti');
      final before = house.written;

      final fixed = await house.say('sim, mas vence dia 7');
      expect(house.written, before);
      expect(
        house.client.conversations.last[1].content,
        contains('proposta_aberta'),
      );
      expect('${fixed['proposta']}', contains('dia 7'));

      await house.say('sim');
      expect(house.cards.last.dueDay, 7);
      expect(house.cards, hasLength(2));
    });

    test('se a Juju perguntou outra coisa depois, o sim é para ela, e não '
        'para a proposta', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
        jujuText('Já existe um gasto igual. É outro?'),
        jujuText('Certo.'),
      ]);
      await house.say('cadastra o Jabuti');
      final before = house.written;
      await house.say('gastei 50 no mercado');

      await house.say('sim');

      expect(house.written, before);
      expect(house.client.conversations, hasLength(3));
    });

    test('o botão de um cartão antigo não confirma a proposta nova', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
        ask('cadastrar_cartao', {..._jabuti, 'nome': 'Arara'}),
      ]);
      final first = await house.say('cadastra o Jabuti');
      final second = await house.say('não, cadastra o Arara');
      final before = house.written;
      String idOf(Map<String, Object?> body) =>
          '${(body['proposta']! as Map)['id']}';

      final old = await house.say('sim', proposalId: idOf(first));
      expect(old['text'], contains('já não vale'));
      expect(house.written, before);

      await house.say('sim', proposalId: idOf(second));
      expect(house.cards.last.name, 'Arara');
    });

    test(
      'a proposta é da conversa: o sim de outro aparelho não a confirma',
      () async {
        final house = await RegistryHouse.open([
          ask('cadastrar_cartao', _jabuti),
          jujuText('Não há nada para confirmar.'),
        ]);
        await house.say('cadastra o Jabuti');
        final before = house.written;

        await house.say('sim', device: 'tablet');

        expect(house.written, before);
      },
    );

    test('o livro mudou entre a pergunta e o sim: nada é gravado, e a '
        'pessoa fica sabendo', () async {
      final house = await RegistryHouse.open([
        ask('corrigir_cartao', {'cartao_id': 'card-ipe', 'dia_vencimento': 12}),
        ask('apagar_cadastro', {'tipo': 'cartao', 'id': 'card-ipe'}),
      ]);
      await house.say('o Ipê vence dia 12');
      await house.say('apaga o Ipê', device: 'tablet');
      await house.say('sim', device: 'tablet');
      final before = house.written;

      final body = await house.say('sim');

      expect(body['text'], contains('mudou desde que eu perguntei'));
      expect(house.written, before);
    });

    test('na voz, a pergunta sai como frase, e a última linha traz a '
        'proposta', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
      ]);

      final (_, _, lines) = await house.server.callLines(
        '/v1/assistant/ask',
        body: {'message': 'cadastra o Jabuti', 'voice': true, 'stream': true},
        token: house.server.token(),
      );

      expect(lines.first['piece'], endsWith('Posso guardar?'));
      final answer = lines.last['answer']! as Map;
      expect(answer['proposta'], containsPair('titulo', 'Cartão novo'));
      expect(answer['text'], lines.first['piece']);
    });

    test('um gasto e um cadastro na mesma frase: o gasto grava, o cadastro '
        'espera', () async {
      final spend = ask('lancar_despesa', {
        'descricao': 'Feira',
        'valor_centavos': 3000,
        'categoria_id': 'groceries',
      });
      final register = ask('cadastrar_cartao', _jabuti);
      final house = await RegistryHouse.open([
        jujuBoth([...spend.toolCalls, ...register.toolCalls]),
      ]);

      final body = await house.say('gastei 30 na feira e cadastra o Jabuti');

      expect(body['text'], allOf(startsWith('Lancei'), endsWith('guardar?')));
      expect(body['actions'], hasLength(1));
      expect(house.cards, hasLength(1));
    });

    test('RN-906 · a sessão da web nem recebe as ferramentas do cadastro nem '
        'confirma', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
        jujuText('Isso se faz no celular.'),
      ]);
      final before = house.written;

      final (_, body) = await house.server.call(
        'POST',
        '/v1/assistant/ask',
        body: {'message': 'cadastra o Jabuti'},
        token: house.server.token(scope: SessionScope.webReadOnly),
      );

      expect(body.containsKey('proposta'), isFalse);
      expect(house.written, before);
      expect(
        house.client.offered.first.map((tool) => tool.name),
        isNot(contains('cadastrar_cartao')),
      );
    });

    test('RN-1171 · o sim vale mesmo com o orçamento da IA esgotado', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _jabuti),
      ], monthlyLimit: 2);
      await house.say('cadastra o Jabuti');
      await expectLater(house.say('quanto eu tenho?'), throwsStateError);

      expect((await house.say('sim'))['text'], 'Guardei o cartão Jabuti.');
    });
  });
}
