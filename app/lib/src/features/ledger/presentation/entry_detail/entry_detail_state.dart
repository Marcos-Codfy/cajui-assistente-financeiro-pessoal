import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do detalhe de um lançamento. A tela faz `switch` exaustivo
/// sobre eles (ADR-002).
@immutable
sealed class EntryDetailState {
  const new();
}

/// O livro ainda está abrindo.
final class EntryDetailLoading extends EntryDetailState {
  /// Cria o estado de carregamento.
  const new();
}

/// Cancelado: não há mais o que mostrar, e a tela já está fechando.
final class EntryDetailGone extends EntryDetailState {
  /// Cria o estado de lançamento que saiu das contas.
  const new();
}

/// O lançamento no seu estado mais recente, pronto para desenhar.
final class EntryDetailReady extends EntryDetailState {
  /// Cria o estado com o lançamento e o que dá para fazer com ele.
  const new({
    required this.book,
    required this.entry,
    required this.today,
    required this.caption,
    required this.canReverse,
    this.confirmingCancel = false,
  });

  /// O livro, de onde saem os nomes das formas de pagamento e os estornos.
  final LedgerBook book;

  /// O lançamento.
  final Entry entry;

  /// O dia de hoje, para dizer "hoje" e "ontem".
  final LocalDate today;

  /// "Mercado · hoje": a categoria e o dia.
  final String caption;

  /// Se ainda há o que estornar. Compra parcelada ainda não tem estorno:
  /// como a devolução encerra as parcelas que faltam não está decidido, e o
  /// app não inventa a regra.
  final bool canReverse;

  /// Se o primeiro toque em "Cancelar lançamento" já armou o botão: o
  /// segundo cancela. É a confirmação sem tela.
  final bool confirmingCancel;

  /// O mesmo estado, com o botão de cancelar armado ou desarmado.
  EntryDetailReady withConfirming({required bool confirming}) =>
      EntryDetailReady(
        book: book,
        entry: entry,
        today: today,
        caption: caption,
        canReverse: canReverse,
        confirmingCancel: confirming,
      );
}
