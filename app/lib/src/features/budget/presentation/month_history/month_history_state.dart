import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do "Mês a mês". A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class MonthHistoryState {
  const new();
}

/// Ainda não há mês para mostrar: o livro está abrindo, ou não tem nenhum
/// lançamento nem entrada.
final class MonthHistoryEmpty extends MonthHistoryState {
  /// Cria o estado vazio.
  const new();
}

/// Os meses, do mais novo ao mais antigo, já contados pelo domínio.
final class MonthHistoryReady extends MonthHistoryState {
  /// Cria o estado com os meses [history].
  const new({
    required this.history,
    required this.current,
    required this.showsChart,
  });

  /// Os meses, do mais novo ao mais antigo.
  final List<MonthRecord> history;

  /// O mês de hoje, que ainda está acontecendo.
  final BudgetMonth current;

  /// Se as barras aparecem: com um mês só, não há o que comparar.
  final bool showsChart;
}
