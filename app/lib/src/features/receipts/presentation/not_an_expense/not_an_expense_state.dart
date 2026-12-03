import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados da tela do comprovante que não é despesa (RN-756, RN-759). A
/// tela faz `switch` exaustivo sobre eles: estado novo sem desenho não
/// compila (ADR-002).
@immutable
sealed class NotAnExpenseState {
  const new();
}

/// O comprovante explicado, com as saídas que cabem a ele.
final class NotAnExpenseReady extends NotAnExpenseState {
  /// Cria o estado com o que a tela mostra.
  const new({
    required this.isCardPayment,
    required this.inDoubt,
    required this.readSummary,
    required this.cardChoices,
    required this.card,
    required this.visited,
  });

  /// Pagamento de fatura; quando falso, é transferência entre contas suas.
  final bool isCardPayment;

  /// Se só a IA achou que não era compra: a tela pergunta, e "É uma
  /// despesa" fica à mão (RN-757).
  final bool inDoubt;

  /// O que foi lido — "Li R$ 150,00, ontem. " —, para a pessoa conferir
  /// antes de abrir a fatura. Vazio quando não se leu o valor.
  final String readSummary;

  /// Os cartões para escolher de qual é a fatura. Vazio quando não é
  /// fatura ou quando só há um cartão.
  final List<CreditCard> cardChoices;

  /// O cartão da fatura: o escolhido, ou o único cadastrado.
  final CreditCard? card;

  /// Se a pessoa já foi à fatura: aí a saída principal é "Pronto".
  final bool visited;

  /// Se dá para abrir a fatura: é pagamento de fatura, o cartão está
  /// definido e a pessoa ainda não foi lá.
  bool get canOpenStatement => isCardPayment && card != null && !visited;
}
