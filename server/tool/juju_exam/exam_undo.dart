import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';

/// O Desfazer do app, em pedidos ao servidor.
abstract final class ExamUndo {
  /// Os pedidos que desfazem o que a resposta [body] gravou.
  static List<(String method, String path, Map<String, Object?> body)> of(
    Map<String, Object?> body,
  ) => [
    for (final action in body['actions'] as List? ?? const [])
      if (action is Map) _undo('${action['kind']}', '${action['id']}'),
  ];

  static (String, String, Map<String, Object?>) _undo(String kind, String id) =>
      switch (kind) {
        'recorded' => ('DELETE', '/v1/entries/$id', const {}),
        'cardSaved' => _retired(RetiredKind.card, id),
        'debtSaved' || 'installmentSaved' => _retired(RetiredKind.debt, id),
        'debtRemoved' => _retired(RetiredKind.debt, id, isRestored: true),
        _ => throw UnsupportedError('desfazer de $kind não está na prova'),
      };

  static (String, String, Map<String, Object?>) _retired(
    RetiredKind kind,
    String id, {
    bool isRestored = false,
  }) {
    final fact = ItemRetired(
      kind: kind,
      itemId: id,
      // Depois da hora da prova, para valer sobre o que ela gravou.
      definedAt: DateTime.utc(2026, 12, 20, 16),
      isRestored: isRestored,
    );
    return (
      'POST',
      '/v1/facts',
      {
        'id': fact.id,
        'type': MoneyFactCodec.typeOf(fact),
        'payload': MoneyFactCodec.encode(fact),
      },
    );
  }
}
