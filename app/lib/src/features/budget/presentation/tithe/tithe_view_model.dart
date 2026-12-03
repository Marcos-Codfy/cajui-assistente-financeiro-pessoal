import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do dízimo (ADR-002): um percentual da renda em dinheiro, que
/// pode ser zero (regra 5 da planilha).
///
/// Cuida de **gravar** a escolha no plano e de dar nome às fichas. A tela só
/// desenha e diz o que a pessoa tocou.
class TitheViewModel extends Notifier<TitheState> {
  /// As opções, em centésimos de por cento: não pago, 5% e 10%.
  static const options = [0, 500, 1000];

  /// O nome de [basisPoints] na tela: "Não pago", "10%", "12,5%". Fica aqui
  /// porque "Minhas contas" mostra o dízimo com o mesmo nome.
  static String labelOf(int basisPoints) {
    if (basisPoints == 0) return 'Não pago';
    if (basisPoints % 100 == 0) return '${basisPoints ~/ 100}%';
    return '${(basisPoints / 100).toString().replaceAll('.', ',')}%';
  }

  // Ficam fora do estado porque o plano pode mudar no meio da gravação — a
  // própria escolha muda o plano —, e o `build` refeito não pode esquecer
  // que já se está gravando ou que já gravou.
  bool _saving = false;
  bool _saved = false;

  /// A ficha tocada: marcada já no toque, antes de o plano gravar.
  int? _chosen;

  @override
  TitheState build() => _compose(ref.watch(financesProvider)?.plan);

  TitheState _compose(BudgetPlan? plan) {
    final chosen = (plan ?? BudgetPlan.empty).titheBasisPoints;
    final shown = _optionsFor(_chosen ?? chosen);
    if (_saved) return TitheSaved(options: shown);
    return TitheChoosing(options: shown, saving: _saving);
  }

  BudgetPlan? get _plan => ref.read(financesProvider)?.plan;

  static List<TitheOption> _optionsFor(int chosen) => [
    for (final basisPoints in options)
      (
        basisPoints: basisPoints,
        label: labelOf(basisPoints),
        selected: basisPoints == chosen,
      ),
  ];

  /// Grava [basisPoints] como o dízimo do plano. A trava segura o segundo
  /// toque: cada gravação é um fato a mais no livro, nos dois aparelhos.
  Future<void> choose(int basisPoints) async {
    if (_saving || _saved) return;
    _saving = true;
    _chosen = basisPoints;
    state = _compose(_plan);
    await ref
        .read(planServiceProvider)
        .change((plan) => plan.copyWith(titheBasisPoints: basisPoints));
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    _saving = false;
    _saved = true;
    state = _compose(_plan);
  }
}

/// O ViewModel do dízimo. Descartado ao fechar a tela.
final NotifierProvider<TitheViewModel, TitheState> titheViewModelProvider =
    NotifierProvider.autoDispose(TitheViewModel.new);
