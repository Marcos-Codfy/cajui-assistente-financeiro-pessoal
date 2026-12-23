import 'package:cajui/src/core/feedback/undo_controller.dart';
import 'package:cajui/src/features/ledger/application/registry_service.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Apagar um cadastro já com "Desfazer" na mão, igual em toda tela: nada
/// pergunta "tem certeza?", porque o toque errado se desfaz.
class RemovalActions {
  /// Usa o cadastro por [ref].
  const new(this.ref);

  /// Acesso às portas.
  final Ref ref;

  /// Apaga o cadastro [id] do tipo [kind]. [message] é o que o aviso diz.
  Future<void> remove(
    RetiredKind kind,
    String id, {
    required String message,
  }) async {
    final registry = ref.read(registryServiceProvider);
    final undo = ref.read(undoProvider.notifier);
    await registry.retire(kind, id);
    undo.offer(message, () => registry.restore(kind, id));
  }
}

/// O apagar das telas.
final removalActionsProvider = Provider<RemovalActions>(RemovalActions.new);
