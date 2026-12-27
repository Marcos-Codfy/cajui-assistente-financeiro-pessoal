import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/assistant/registry/registry_tool_catalog.dart';
import 'package:server/src/demo/demo_turn.dart';
import 'package:server/src/demo/registry/registry_phrase.dart';
import 'package:server/src/demo/registry/registry_request.dart';

/// Os pedidos sobre o cadastro na demonstração: guardar, corrigir, apagar e
/// devolver cartão, parcela, dívida e conta fixa.
///
/// A ferramenta é a de verdade: ela monta a proposta, e quem grava é o "sim",
/// tratado pelo servidor antes de chegar aqui.
abstract final class DemoRegistry {
  static const Map<RegistryItem, String> _example = {
    RegistryItem.card: '"cadastra o cartão Arara, fecha dia 3 e vence dia 10"',
    RegistryItem.installment:
        '"comprei uma TV no Ipê em 10 vezes de 120, já paguei 3"',
    RegistryItem.debt:
        '"cadastra a dívida com a Loja do Zeca, 10 parcelas de 150, paguei 2, '
        'vence dia 5"',
    RegistryItem.fixedBill:
        '"cadastra a conta fixa Internet de 90 todo dia 15"',
  };

  static const Map<RegistryItem, List<String>> _required = {
    RegistryItem.card: ['nome', 'dia_fechamento', 'dia_vencimento'],
    RegistryItem.installment: [
      'cartao_id', 'descricao', 'valor_parcela_centavos', 'total_parcelas', //
    ],
    RegistryItem.debt: ['credor'],
    RegistryItem.fixedBill: [
      'nome', 'valor_centavos', 'dia_vencimento', 'categoria_id', //
    ],
  };

  static const Map<RegistryItem, List<String>> _naming = {
    RegistryItem.card: ['nome'],
    RegistryItem.installment: ['descricao'],
    RegistryItem.debt: ['credor'],
    RegistryItem.fixedBill: ['nome'],
  };

  static const Map<RegistryItem, String> _register = {
    RegistryItem.card: RegistryToolCatalog.registerCard,
    RegistryItem.installment: RegistryToolCatalog.registerInstallment,
    RegistryItem.debt: RegistryToolCatalog.registerDebt,
    RegistryItem.fixedBill: RegistryToolCatalog.registerBill,
  };

  static const Map<RegistryItem, (String, String)> _correct = {
    RegistryItem.card: (RegistryToolCatalog.correctCard, 'cartao_id'),
    RegistryItem.installment: (
      RegistryToolCatalog.correctInstallment,
      'parcela_id',
    ),
    RegistryItem.debt: (RegistryToolCatalog.correctDebt, 'divida_id'),
    RegistryItem.fixedBill: (RegistryToolCatalog.correctBill, 'conta_fixa_id'),
  };

  /// "cadastra o cartão Arara, fecha dia 3 e vence dia 10".
  static ChatReply register(DemoTurn turn) {
    final item = RegistryPhrase.itemOf(turn.question);
    if (item == null) return turn.say(_whatToSay);
    final several = turn.draws ? RegistryRequest.cards(turn.question) : null;
    if (several != null && turn.results[_register[item]] == null) {
      return turn.callAll(RegistryToolCatalog.registerCard, several);
    }
    final arguments = RegistryRequest.register(
      item,
      turn.question,
      turn.catalog,
    );
    // Com a ficha na tela basta saber de quem se fala: o resto ela pergunta.
    final needed = turn.draws ? _naming[item]! : _required[item]!;
    if (!needed.every(arguments.containsKey)) {
      return turn.say(
        'Faltou um dado para guardar. Diga tudo numa frase, por exemplo: '
        '${_example[item]}.',
      );
    }
    return _ask(turn, _register[item]!, arguments);
  }

  static final _whatToSay =
      'Cadastro cartão, parcela, dívida e conta fixa. Por exemplo: '
      '${_example[RegistryItem.card]}.';

  /// "o limite do Ipê agora é 3000", "o aluguel subiu para 1100".
  static ChatReply correct(DemoTurn turn) {
    final target = _target(turn);
    if (target == null) return turn.say(_which(turn));
    final (item, id) = target;
    final changes = RegistryRequest.changes(item, turn.question);
    if (changes.isEmpty) {
      return turn.say(
        'O que muda? Diga o valor novo, por exemplo "vence dia 8".',
      );
    }
    final (tool, key) = _correct[item]!;
    return _ask(turn, tool, {key: id, ...changes});
  }

  /// "apaga o cartão Ipê", "encerra a internet".
  static ChatReply remove(DemoTurn turn) {
    final target = _target(turn);
    if (target == null) return turn.say(_which(turn));
    return _ask(turn, RegistryToolCatalog.remove, {
      'tipo': target.$1.wire,
      'id': target.$2,
    });
  }

  /// "devolve o cartão Ipê". O que foi apagado não está mais no cadastro que
  /// acompanha a pergunta, e por isso vai pelo nome, que a ferramenta sabe
  /// procurar.
  static ChatReply restore(DemoTurn turn) {
    final item =
        RegistryPhrase.itemOf(turn.question) ??
        _target(turn)?.$1 ??
        RegistryItem.card;
    final name =
        turn.catalog.itemIn(item, turn.question) ??
        RegistryRequest.targetName(turn.question);
    if (name == null) return turn.say(_which(turn));
    final done = turn.results[RegistryToolCatalog.undo];
    if (done != null && done['erro'] == null) {
      return turn.say('Pronto, ${done['desfeito']} voltou a como estava.');
    }
    return _ask(turn, RegistryToolCatalog.undo, {
      'tipo': item.wire,
      'id': name,
    });
  }

  /// Muda a proposta aberta com o que a frase traz de novo: "não, o valor é
  /// 130". Devolve `null` quando não há proposta ou nada muda nela.
  static ChatReply? amend(DemoTurn turn) {
    final open = turn.catalog.openProposal;
    final tool = open?['ferramenta'];
    final arguments = open?['argumentos'];
    if (arguments is! Map) return null;
    final item = _itemOfTool('$tool');
    if (item == null) return null;
    final current = arguments.cast<String, Object?>();
    final changes = RegistryRequest.changes(
      item,
      turn.question,
      current: current,
    );
    if (changes.isEmpty) return null;
    final kept = {...current};
    // As duas dizem a mesma coisa de jeitos diferentes: vale a última dita.
    if (changes.containsKey('parcelas_pagas')) kept.remove('proxima_parcela');
    if (changes.containsKey('proxima_parcela')) kept.remove('parcelas_pagas');
    return _ask(turn, '$tool', {...kept, ...changes});
  }

  static RegistryItem? _itemOfTool(String tool) => RegistryItem.values
      .where((item) => _register[item] == tool || _correct[item]!.$1 == tool)
      .firstOrNull;

  /// O item citado. O tipo dito na frase vale mais; sem ele, o primeiro que
  /// tiver o nome.
  static (RegistryItem, String)? _target(DemoTurn turn) {
    final said = RegistryPhrase.itemOf(turn.question);
    // "parcela" serve para a dívida e para a compra no cartão.
    final kinds = {?said, ...RegistryItem.values};
    for (final kind in kinds) {
      final id = turn.catalog.itemIn(kind, turn.question);
      if (id != null) return (kind, id);
    }
    final only = said == null ? null : turn.catalog.onlyItem(said);
    return only == null ? null : (said!, only);
  }

  static String _which(DemoTurn turn) {
    final names = turn.catalog.itemNames;
    return names.isEmpty
        ? 'Ainda não há nada no cadastro. $_whatToSay'
        : 'Qual deles? No cadastro há: ${names.join(', ')}.';
  }

  /// Pede [tool]; na volta seguinte, a recusa vai para a pessoa. Quando a
  /// ferramenta monta a proposta, o servidor encerra a vez, e esta parte não
  /// roda.
  static ChatReply _ask(
    DemoTurn turn,
    String tool,
    Map<String, Object?> arguments,
  ) {
    final refused = turn.results[tool]?['erro'];
    return refused == null
        ? turn.call(tool, arguments)
        : turn.say('Não deu: $refused.');
  }
}
