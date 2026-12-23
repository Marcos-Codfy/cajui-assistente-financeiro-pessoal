import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/shared/edit_stamp.dart';
import 'package:meta/meta.dart';

/// O saldo que a pessoa viu no banco e contou ao app (RN-1131).
///
/// A partir dele o saldo anda sozinho com o que entra e sai. O que já
/// estava lançado naquele dia está em [covered]: sem isso, o almoço lançado
/// antes de informar o saldo seria descontado duas vezes, e o lançado
/// depois, nenhuma.
@immutable
final class BalanceAnchor {
  /// Cria o saldo informado.
  const new({
    required this.amount,
    required this.on,
    required this.definedAt,
    this.covered = const {},
  });

  /// O saldo na conta. Pode ser negativo: cheque especial existe.
  final Money amount;

  /// O dia em que foi informado.
  final LocalDate on;

  /// Os movimentos daquele dia que já estavam no saldo informado.
  final Set<String> covered;

  /// Quando foi informado. Entre dois aparelhos, vale o mais novo.
  final DateTime definedAt;

  /// O mais novo de [anchors]; nulo sem nenhum.
  static BalanceAnchor? newest(Iterable<BalanceAnchor> anchors) =>
      anchors.isEmpty
      ? null
      : anchors.reduce(
          (a, b) => EditStamp.isNewer(a.definedAt, b.definedAt) ? a : b,
        );
}
