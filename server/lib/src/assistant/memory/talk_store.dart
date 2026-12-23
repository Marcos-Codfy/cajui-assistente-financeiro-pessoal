import 'dart:convert';

import 'package:persistence/persistence.dart';
import 'package:server/src/assistant/memory/talk_codec.dart';
import 'package:server/src/assistant/talk_turn.dart';

/// Guarda a janela da conversa em disco, para ela sobreviver a um reinício do
/// servidor (RN-1176).
///
/// Usa o arquivo de resumo do pacote de persistência: cifrado com a chave dos
/// dados, e trocado de uma vez só, então uma queda no meio deixa o anterior
/// inteiro. Fica fora do registro de eventos (RN-956), e por isso pode ser
/// apagado de verdade.
final class TalkStore {
  /// Cria o depósito sobre o arquivo de resumo. [warn] recebe o aviso de falha, que
  /// nunca leva conteúdo.
  new(this._snapshots, {this.warn});

  final SnapshotStore _snapshots;

  /// Para onde vai o aviso de que não deu para guardar.
  final void Function(String line)? warn;

  /// O nome do arquivo, sem a extensão.
  static const name = 'juju-conversa';

  /// O teto do arquivo, antes de cifrar. Acima dele saem as conversas mais
  /// antigas.
  static const maxChars = 200000;

  Map<String, List<TalkTurn>>? _next;
  Future<void>? _writing;

  /// As conversas guardadas. Arquivo ausente, adulterado ou de outra versão
  /// vale como nenhum: a conversa recomeça, e o servidor sobe.
  Future<Map<String, List<TalkTurn>>> load() async {
    try {
      final json = await _snapshots.read(name);
      return json == null ? {} : TalkCodec.decode(json);
    } on Object {
      warn?.call('conversa guardada não abriu: começando sem ela');
      return {};
    }
  }

  /// Guarda [bySession]. Uma gravação por vez, sempre com a versão mais nova:
  /// duas ao mesmo tempo disputariam o mesmo arquivo.
  Future<void> save(Map<String, List<TalkTurn>> bySession) {
    _next = bySession;
    return _writing ??= _drain();
  }

  Future<void> _drain() async {
    while (_next != null) {
      final talks = _next!;
      _next = null;
      try {
        await _snapshots.write(name, _fitting(talks));
      } on Object {
        warn?.call('a conversa não pôde ser guardada');
      }
    }
    // Na mesma volta em que se viu que não há mais nada: um pedido que chegue
    // depois começa outra gravação, em vez de se pendurar nesta.
    _writing = null;
  }

  static Map<String, Object?> _fitting(Map<String, List<TalkTurn>> talks) {
    final kept = {...talks};
    var json = TalkCodec.encode(kept);
    while (kept.isNotEmpty && jsonEncode(json).length > maxChars) {
      kept.remove(kept.keys.first);
      json = TalkCodec.encode(kept);
    }
    return json;
  }
}
