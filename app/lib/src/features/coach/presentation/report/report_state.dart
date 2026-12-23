import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do relatório. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class ReportState {
  const new();
}

/// O livro ainda está abrindo.
final class ReportLoading extends ReportState {
  /// Cria o estado de carregamento.
  const new();
}

/// O relatório, já respondido pelo domínio.
final class ReportReady extends ReportState {
  /// Cria o estado.
  const new({
    required this.report,
    required this.isMonth,
    required this.step,
    this.pace,
  });

  /// O que aconteceu nos dias escolhidos.
  final PeriodReport report;

  /// Se é o mês até hoje; senão, os últimos sete dias.
  final bool isMonth;

  /// A próxima atitude (RN-1151).
  final NextStep step;

  /// O ritmo do mês; nulo na semana e no começo do mês (RN-1154).
  final MonthPace? pace;
}
