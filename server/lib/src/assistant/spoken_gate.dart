import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/claim_check.dart';

/// Deixa sair, frase a frase, o texto que a IA vai escrevendo (BL-138,
/// 07/12/2026), sem abrir mão da conferência de valores (RN-943).
///
/// Antes, a resposta inteira era conferida e só então ia para o app. Agora
/// cada frase sai assim que termina — e só sai se todo valor em reais dela
/// estiver em [known]. A primeira frase com um valor sem origem fecha a
/// porta: dali em diante nada mais sai, e a resposta inteira, corrigida ou
/// de formato fixo, chega no fim pelo caminho de sempre. Assim o que a Juju
/// já falou nunca tem número errado.
///
/// "Lancei R$ 45,00" também espera: enquanto nada foi gravado nesta pergunta,
/// a frase fica retida até a rodada acabar, e o laço decide (RN-1156).
final class SpokenGate {
  /// Cria a porta. [known] é o conjunto vivo dos valores conhecidos: as
  /// ferramentas acrescentam nele, e a porta vê na hora. [_onReset] avisa
  /// que as frases já soltas eram de uma rodada que pediu ferramentas.
  new({required this.known, required this._onPiece, this._onReset});

  /// A porta que também anota em [trace] a hora de cada frase; nula quando a
  /// resposta vai inteira, sem [onPiece].
  static SpokenGate? traced(
    Set<int> known,
    void Function(String piece)? onPiece,
    void Function()? onReset,
    AskTrace trace,
  ) => onPiece == null
      ? null
      : SpokenGate(
          known: known,
          onReset: onReset,
          onPiece: (piece) {
            trace.sentence();
            onPiece(piece);
          },
        );

  /// Os valores que a resposta pode citar.
  final Set<int> known;

  final void Function(String piece) _onPiece;
  final void Function()? _onReset;
  final _pending = StringBuffer();
  bool _closed = false;
  bool _held = false;
  bool _wrote = false;
  int _sentThisRound = 0;
  final _spoken = <String>[];
  bool _told = false;

  /// O fim de uma frase: ponto, exclamação ou interrogação seguidos de
  /// espaço, ou a quebra de linha. "R$ 1.240,50" não termina frase: depois
  /// do ponto vem dígito; a quebra logo depois de "R$" também não: o
  /// valor ficaria sozinho no pedaço seguinte, sem o "R$" que a conferência
  /// procura (revisão de 07/12/2026).
  static final _end = RegExp(r'(?<!R\$[\s*_~`]*)(?:[.!?]+\s+|\n+)');

  /// Separa uma frase da outra; não aparece em texto nenhum.
  static const _cut = '\u0000';

  /// O que a IA diz quando não tem nada a acrescentar à confirmação.
  static final _nothing = RegExp(
    r'^(?:ok|pronto|certo)\W*$',
    caseSensitive: false,
  );

  /// Se a porta fechou por um valor sem origem.
  bool get isClosed => _closed;

  /// Algo foi gravado nesta pergunta: dizer que gravou passou a ser verdade.
  void recordWrite() => _wrote = true;

  /// O servidor confirma na hora o que gravou (`WriteReceipt`). Dali em
  /// diante, a IA repetir a confirmação não sai, e nada do que já se ouviu
  /// volta atrás.
  void tell(String receipt) {
    if (_closed) return;
    _told = true;
    _send(receipt);
  }

  /// O que já se ouviu, quando inclui uma confirmação do servidor; senão,
  /// `null`.
  String? get told => _told ? _spoken.join(' ') : null;

  /// A resposta inteira, com o texto [content] da última rodada: depois de
  /// uma confirmação, é o que se ouviu, e mais o texto refeito, que não
  /// passa pela porta, sem confirmar de novo o mesmo.
  String whole(String content) => _told
      ? [..._spoken, if (_closed) ..._unsaid(content)].join(' ')
      : content;

  /// As frases de [content] que não repetem a confirmação.
  Iterable<String> _unsaid(String content) => content
      .splitMapJoin(_end, onMatch: (end) => '${end[0]!.trimRight()}$_cut')
      .split(_cut)
      .map(AssistantAnswer.plain)
      .where((part) => part.isNotEmpty && !_repeats(part));

  static bool _repeats(String plain) =>
      _nothing.hasMatch(plain) || ClaimCheck.isIn(plain);

  /// Mais um pedaço do texto da IA.
  void add(String text) {
    if (_closed) return;
    _pending.write(text);
    var rest = _pending.toString();
    for (var end = _end.firstMatch(rest); end != null && !_closed;) {
      _offer(rest.substring(0, end.end));
      rest = rest.substring(end.end);
      end = _end.firstMatch(rest);
    }
    _pending.clear();
    if (!_closed) _pending.write(rest);
  }

  /// A rodada acabou. Se ela foi a resposta, o resto sem ponto final também
  /// é frase; se ela pediu ferramentas, o resto fica de fora — a resposta
  /// de verdade vem na rodada seguinte.
  ///
  /// Frase que já saiu numa rodada que pediu ferramentas ("Vou conferir.")
  /// não é começo da resposta: [_onReset] avisa, e quem fala conta a
  /// resposta de verdade do zero (revisão de 07/12/2026).
  void endRound({required bool answered}) {
    final rest = _pending.toString();
    _pending.clear();
    if (answered && !_closed) _offer(rest);
    if (!answered && !_told && _sentThisRound > 0) {
      _spoken.clear();
      _onReset?.call();
    }
    _sentThisRound = 0;
    _held = false;
  }

  /// Fecha a porta: a resposta vai ser refeita, e o que vier não sai mais
  /// aos pedaços.
  void close() => _closed = true;

  void _offer(String sentence) {
    final plain = AssistantAnswer.plain(sentence);
    if (plain.isEmpty || _held) return;
    if (_told && _repeats(plain)) return;
    if (!_wrote && ClaimCheck.isIn(plain)) {
      _held = true;
      return;
    }
    if (AssistantAnswer.isMarkup(plain) ||
        AmountCheck.unknownIn(plain, known).isNotEmpty) {
      _closed = true;
      return;
    }
    // Entre uma ferramenta e outra, a IA às vezes repete a frase inteira.
    if (_spoken.contains(plain)) return;
    _sentThisRound++;
    _send(plain);
  }

  void _send(String sentence) {
    _spoken.add(sentence);
    _onPiece(sentence);
  }
}
