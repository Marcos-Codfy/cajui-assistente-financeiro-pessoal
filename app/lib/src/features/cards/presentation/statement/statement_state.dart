import 'package:cajui/src/features/cards/application/statement_view.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Uma fatura que tem compra, com o título que a tela mostra acima dela.
typedef StatementPart = ({StatementView view, String title});

/// Os estados da tela da fatura. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class StatementState {
  const new();
}

/// O livro ainda está abrindo. [title] é o nome do cartão, que a tela já
/// mostra no alto enquanto espera.
final class StatementLoading extends StatementState {
  /// Cria o estado de carregamento.
  const new(this.title);

  /// O nome do cartão.
  final String title;
}

/// A fatura pronta para desenhar.
final class StatementReady extends StatementState {
  /// Cria o estado com o que o domínio calculou.
  const new({
    required this.card,
    required this.book,
    required this.limit,
    required this.parts,
  });

  /// A versão mais nova do cartão: alterado pela tela de edição, o nome e o
  /// limite mudam aqui sem precisar voltar e abrir a fatura de novo.
  final CreditCard card;

  /// O livro, de onde a seção tira os nomes das categorias.
  final LedgerBook book;

  /// Quanto do limite está tomado (RN-305); `null` sem limite informado.
  final CardLimitUsage? limit;

  /// As faturas com compra — a fechada e a aberta —, já com o título.
  final List<StatementPart> parts;

  /// Se nenhuma das duas faturas tem compra ainda.
  bool get nothingYet => parts.isEmpty;
}
