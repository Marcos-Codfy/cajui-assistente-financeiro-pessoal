import 'package:gallery/src/pages/screens/assistant/statement_sample.dart';
import 'package:gallery/src/pages/screens/assistant/statement_step.dart';

/// Uma fala já passada: o que a Juju disse e o que a pessoa respondeu,
/// quando respondeu.
typedef StatementTurn = ({String juju, String? answer});

/// A conversa do extrato sem tela: o que já foi dito, o que foi decidido e
/// o passo de agora — como o estado da conversa no app.
///
/// Fica à parte do widget para que a ordem dos passos e a conta do "Pode
/// lançar" se leiam de uma vez. Como no app, toda fala respondida entra no
/// histórico como fala comum, e só a fala de agora tem botões.
class StatementScript {
  /// Cria a conversa logo depois da leitura: só o resumo dito.
  new();

  /// A conversa com tudo respondido, a um toque de lançar.
  factory answered() => StatementScript()
    ..pick(StatementSample.cards.first)
    ..installments(launch: false)
    ..confirmBlock()
    ..pick('Alguém da casa')
    ..pick('Padaria')
    ..already(include: false);

  /// O que já foi dito, a começar pelo resumo.
  final List<StatementTurn> history = [
    (juju: StatementSample.summary, answer: null),
  ];

  /// As listas abertas: as parcelas, o bloco e o que já estava.
  final Set<StatementStep> expanded = {};

  String? _card;
  bool? _installments;
  bool _checked = false;
  bool _correcting = false;
  final List<String> _corrections = [];
  String? _kind;
  String? _pixCategory;
  String? _category;
  bool? _included;
  bool _allShown = false;

  /// Se o lote já foi gravado.
  bool launched = false;

  static final int _lines = StatementSample.marketLines.length;

  static bool _counts(String? answer) =>
      answer != null && answer != StatementSample.skip;

  /// O que entra no lote: os certos, as parcelas se a pessoa mandou lançar,
  /// as compras corrigidas que não saíram, as dúvidas respondidas e as que
  /// já estavam, se a pessoa pediu para incluir.
  int get count =>
      StatementSample.sureCount +
      (_correcting
          ? _corrections.where(_counts).length -
                StatementSample.marketLines.length
          : 0) +
      (_installments ?? false ? StatementSample.installmentCount : 0) +
      (_counts(_category) ? 1 : 0) +
      (_kind == StatementSample.expense && _counts(_pixCategory) ? 1 : 0) +
      (_included ?? false ? StatementSample.alreadyCount : 0);

  /// O passo de agora.
  StatementStep get step {
    if (launched) return StatementStep.done;
    if (_card == null) return StatementStep.card;
    if (_installments == null) return StatementStep.installments;
    if (!_checked && !_correcting) return StatementStep.block;
    if (_correcting && _corrections.length < _lines) {
      return StatementStep.correction;
    }
    if (_kind == null) return StatementStep.kind;
    if (_kind == StatementSample.expense && _pixCategory == null) {
      return StatementStep.pixCategory;
    }
    if (_category == null) return StatementStep.category;
    if (_included == null) return StatementStep.already;
    return StatementStep.ready;
  }

  /// O que a Juju diz no passo de agora.
  String get said => switch (step) {
    StatementStep.card => StatementSample.whichCard,
    StatementStep.installments => StatementSample.installments,
    StatementStep.block => StatementSample.market,
    StatementStep.correction => StatementSample.correction(_corrections.length),
    StatementStep.kind => StatementSample.kindQuestion,
    StatementStep.pixCategory => StatementSample.pixQuestion,
    StatementStep.category => StatementSample.categoryQuestion,
    StatementStep.already => StatementSample.already,
    StatementStep.ready => StatementSample.ready(count),
    StatementStep.done => StatementSample.settle,
  };

  /// As respostas em chips do passo de agora. Depois de "Outra", todas as
  /// categorias, sem o "Outra".
  List<String> get options => switch (step) {
    StatementStep.card => StatementSample.cards,
    StatementStep.kind => StatementSample.kinds,
    StatementStep.correction ||
    StatementStep.pixCategory => _categories(StatementSample.top),
    StatementStep.category => _categories(StatementSample.padaria),
    _ => const [],
  };

  List<String> _categories(List<String> likely) => [
    ...(_allShown ? StatementSample.all : likely),
    if (!_allShown) StatementSample.other,
    StatementSample.skip,
  ];

  void _say(String answer) {
    history.add((juju: said, answer: answer));
    _allShown = false;
  }

  /// A resposta em chip [answer] ao passo de agora. "Outra" não é resposta:
  /// só abre a lista inteira.
  void pick(String answer) {
    if (answer == StatementSample.other) {
      _allShown = true;
      return;
    }
    final at = step;
    _say(answer);
    switch (at) {
      case StatementStep.card:
        _card = answer;
      case StatementStep.correction:
        _corrections.add(answer);
      case StatementStep.kind:
        _kind = answer;
      case StatementStep.pixCategory:
        _pixCategory = answer;
      case StatementStep.category:
        _category = answer;
      case _:
        break;
    }
  }

  /// As parcelas de outros meses: lançar, ou deixar de fora.
  void installments({required bool launch}) {
    _say(launch ? 'Lançar' : 'Não lançar');
    _installments = launch;
  }

  /// "Confere": o bloco inteiro entra.
  void confirmBlock() {
    _say('Confere');
    _checked = true;
  }

  /// "Corrigir": cada compra do bloco vira uma pergunta de categoria.
  void correct() {
    _say('Corrigir');
    _correcting = true;
  }

  /// O que já estava no Cajui: fica de fora, ou entra mesmo assim.
  void already({required bool include}) {
    _say(include ? 'Incluir todas' : 'Confere');
    _included = include;
  }

  /// "Pode lançar": o que a Juju diz ao gravar entra no histórico.
  void launch() {
    history.add((juju: StatementSample.done(count), answer: null));
    launched = true;
  }

  /// "Desfazer tudo": a conversa volta, com o "Pode lançar" de novo. A
  /// fala entra como o app a guarda: o "Desfiz", e a resposta embaixo.
  void undo() {
    history.add((juju: StatementSample.undone(count), answer: 'Desfazer tudo'));
    launched = false;
  }
}
