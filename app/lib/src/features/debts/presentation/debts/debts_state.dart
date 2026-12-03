import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Uma dívida na lista: a dívida, quanto ainda se deve hoje e, nas abertas,
/// o lugar na fila de quitação.
typedef DebtLine = ({Debt debt, Money owed, int? position});

/// Os estados da tela de dívidas. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class DebtsState {
  const new({required this.canRegister, this.owed});

  /// Se dá para cadastrar dívida: a consulta pela web não grava.
  final bool canRegister;

  /// Quanto ainda devo, com as parcelas de cartão que vão vencer (RN-1032);
  /// `null` quando não há nada. Pode existir mesmo sem dívida cadastrada:
  /// a compra parcelada no cartão também é dívida até a última parcela.
  final Money? owed;
}

/// Nenhuma dívida cadastrada — ou o livro ainda abrindo.
final class DebtsEmpty extends DebtsState {
  /// Cria o estado vazio.
  const new({required super.canRegister, super.owed});
}

/// As dívidas, as abertas na ordem em que vão ser quitadas — "uma de cada
/// vez" — e as quitadas à parte.
final class DebtsListed extends DebtsState {
  /// Cria a lista.
  const new({
    required this.open,
    required this.paidOff,
    required super.canRegister,
    super.owed,
  });

  /// As abertas, numeradas pela fila.
  final List<DebtLine> open;

  /// As quitadas, que ficam no histórico.
  final List<DebtLine> paidOff;
}
