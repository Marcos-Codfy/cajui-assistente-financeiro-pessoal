import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/assistant_answer.dart';

/// Deixa sair, frase a frase, o texto que a IA vai escrevendo (BL-138,
/// 07/12/2026), sem abrir mão da conferência de valores (RN-943).
///
/// Antes, a resposta inteira era conferida e só então ia para o app. Agora
/// cada frase sai assim que termina — e só sai se todo valor em reais dela
/// estiver em [known]. A primeira frase com um valor sem origem fecha a
/// porta: dali em diante nada mais sai, e a resposta inteira, corrigida ou
/// de formato fixo, chega no fim pelo caminho de sempre. Assim o que a Juju
/// já falou nunca tem número errado.
final class SpokenGate {
  /// Cria a porta. [known] é o conjunto vivo dos valores conhecidos: as
  /// ferramentas acrescentam nele, e a porta vê na hora.
  new({required this.known, required this._onPiece});

  /// Os valores que a resposta pode citar.
  final Set<int> known;

  final void Function(String piece) _onPiece;
  final _pending = StringBuffer();
  bool _closed = false;

  /// O fim de uma frase: ponto, exclamação ou interrogação seguidos de
  /// espaço, ou a quebra de linha. "R$ 1.240,50" não termina frase: depois
  /// do ponto vem dígito.
  static final _end = RegExp(r'[.!?]+\s+|\n+');

  /// Se a porta fechou por um valor sem origem.
  bool get isClosed => _closed;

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
  void endRound({required bool answered}) {
    final rest = _pending.toString();
    _pending.clear();
    if (answered && !_closed) _offer(rest);
  }

  /// Fecha a porta: a resposta vai ser refeita, e o que vier não sai mais
  /// aos pedaços.
  void close() => _closed = true;

  void _offer(String sentence) {
    final plain = AssistantAnswer.plain(sentence);
    if (plain.isEmpty) return;
    if (AmountCheck.unknownIn(plain, known).isNotEmpty) {
      _closed = true;
      return;
    }
    _onPiece(plain);
  }
}
