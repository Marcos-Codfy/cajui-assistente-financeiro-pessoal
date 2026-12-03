import 'package:cajui/src/features/ledger/application/entry_draft.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados da conferência de um comprovante (sharing-flow). A tela faz
/// `switch` exaustivo sobre eles: estado novo sem desenho não compila
/// (ADR-002).
@immutable
sealed class CaptureConfirmState {
  const new();
}

/// O livro ainda está abrindo: sem ele não há categorias nem formas de
/// pagamento para preencher o formulário.
final class CaptureConfirmLoading extends CaptureConfirmState {
  /// Cria o estado de espera.
  const new();
}

/// Pronto para conferir: o rascunho inicial do formulário e o livro, de
/// onde o cabeçalho tira as categorias candidatas e os avisos de repetido.
final class CaptureConfirmReady extends CaptureConfirmState {
  /// Cria o estado com o rascunho [draft], o livro [book] e o dia [today].
  const new({required this.draft, required this.book, required this.today});

  /// O rascunho com o que a leitura resolveu. Montado uma vez só: se ele
  /// mudasse a cada mudança do livro, o formulário recomeçaria e apagaria o
  /// que a pessoa corrigiu.
  final EntryDraft draft;

  /// O livro em vigor.
  final LedgerBook book;

  /// O dia de hoje, para os avisos dizerem "hoje" e "ontem".
  final LocalDate today;
}
