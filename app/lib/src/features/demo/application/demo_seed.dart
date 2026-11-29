import 'package:cajui/src/features/demo/application/demo_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_journal.dart';
import 'package:domain/domain.dart';

/// Planta o livro de demonstração no primeiro uso.
///
/// Só num livro vazio: o que a pessoa lançou depois de abrir o app nunca é
/// apagado nem duplicado ao reabrir. O servidor de demonstração recebe tudo
/// pela subida de sempre, como receberia de um celular.
abstract final class DemoSeed {
  /// Grava em [journal] o livro de [DemoBook], contado a partir de [today],
  /// se ele ainda estiver vazio.
  static Future<void> plantIn(LedgerJournal journal, LocalDate today) async {
    if ((await journal.readAll()).isNotEmpty) return;
    for (final event in DemoBook.events(today)) {
      await journal.append(event);
    }
  }
}
