import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados de Meu dinheiro. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class MoneyState {
  const new();
}

/// O livro ainda está abrindo.
final class MoneyLoading extends MoneyState {
  /// Cria o estado de carregamento.
  const new();
}

/// O dinheiro de hoje, já respondido pelo domínio.
final class MoneyReady extends MoneyState {
  /// Cria o estado com [money].
  const new({
    required this.money,
    required this.undoable,
    required this.readOnly,
  });

  /// O saldo, o que falta pagar e o que já foi pago.
  final MoneyNow money;

  /// As chaves dos pagamentos que dá para desfazer.
  final Set<String> undoable;

  /// Consulta pela web: mostra, mas não grava (RN-906).
  final bool readOnly;
}
