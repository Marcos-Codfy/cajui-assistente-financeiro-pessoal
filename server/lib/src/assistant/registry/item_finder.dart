import 'package:domain/domain.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// Acha um item do cadastro pelo id ou pelo nome.
///
/// O id é o caminho certo; o nome existe porque o contexto leva só os
/// primeiros itens de uma lista longa, e a pessoa fala o nome. Nome que serve
/// a mais de um item não escolhe nenhum.
final class ItemFinder<T> {
  /// Procura em [items]; [what] é como a recusa chama o item.
  const new(
    this.items, {
    required this.what,
    required this.idOf,
    required this.nameOf,
  });

  /// Onde procurar.
  final List<T> items;

  /// "cartão", "dívida".
  final String what;

  /// O identificador de um item.
  final String Function(T) idOf;

  /// O nome de um item.
  final String Function(T) nameOf;

  /// Quantos itens a recusa lista.
  static const _listed = 20;

  /// O item [wanted], ou a recusa com os que existem.
  T find(String wanted) =>
      items.where((item) => idOf(item) == wanted).firstOrNull ??
      _named(wanted) ??
      (throw ToolRefusal(_unknown(wanted)));

  /// O item de nome igual a [name], para não cadastrar em dobro.
  T? sameName(String name) =>
      items.where((item) => _key(nameOf(item)) == _key(name)).firstOrNull;

  T? _named(String wanted) {
    final key = _key(wanted);
    final same = items.where((item) => _key(nameOf(item)) == key).toList();
    if (same.length == 1) return same.single;
    final words = key.split(' ').toSet();
    final near = [
      for (final item in items)
        if (words.every(_key(nameOf(item)).split(' ').contains)) item,
    ];
    return near.length == 1 ? near.single : null;
  }

  static String _key(String text) {
    final key = PossibleDuplicate.normalize(text);
    return key.isEmpty ? text.trim().toLowerCase() : key;
  }

  String _unknown(String wanted) {
    if (items.isEmpty) return 'não há $what no cadastro';
    final names = items
        .take(_listed)
        .map((item) => '${idOf(item)} (${nameOf(item)})');
    return '$what não encontrado: "$wanted". Existem: ${names.join(', ')}';
  }
}
