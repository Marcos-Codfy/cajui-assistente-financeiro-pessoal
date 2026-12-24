import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tira cartões e dívidas do cadastro, e os devolve (RN-350).
///
/// Nada é destruído: apagar é mais um fato, e é por isso que o "Desfazer"
/// devolve o item inteiro, com as parcelas e o histórico.
class RegistryService {
  /// Cria o serviço.
  const new(this.ref);

  /// De onde saem o livro e o relógio.
  final Ref ref;

  /// Apaga o item [itemId] do tipo [kind].
  Future<void> retire(RetiredKind kind, String itemId) =>
      _keep(kind, itemId, isRestored: false);

  /// Devolve ao cadastro o item [itemId] do tipo [kind].
  Future<void> restore(RetiredKind kind, String itemId) =>
      _keep(kind, itemId, isRestored: true);

  Future<void> _keep(
    RetiredKind kind,
    String itemId, {
    required bool isRestored,
  }) async {
    final book = await ref.read(ledgerProvider.future);
    await ref
        .read(ledgerProvider.notifier)
        .append(
          MoneyFactKept(
            ItemRetired(
              kind: kind,
              itemId: itemId,
              isRestored: isRestored,
              definedAt: _stampAfter(book.facts, itemId),
            ),
          ),
        );
  }

  /// Desfazer logo em seguida precisa vencer o "apagar", mesmo quando o
  /// relógio do aparelho não andou entre um toque e outro.
  DateTime _stampAfter(List<LedgerEvent> facts, String itemId) {
    var stamp = ref.read(clockProvider).now().toUtc();
    for (final fact in facts) {
      if (fact is! MoneyFactKept) continue;
      final kept = fact.fact;
      if (kept is! ItemRetired || kept.itemId != itemId) continue;
      if (!stamp.isAfter(kept.definedAt)) {
        stamp = kept.definedAt.add(const Duration(milliseconds: 1));
      }
    }
    return stamp;
  }
}

/// O serviço do cadastro.
final registryServiceProvider = Provider<RegistryService>(RegistryService.new);
