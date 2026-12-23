import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/money/application/money_now_provider.dart';
import 'package:cajui/src/features/money/application/money_service.dart';
import 'package:cajui/src/features/money/presentation/money/money_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel de Meu dinheiro (ADR-002): o estado sai do livro, e as ações
/// vão para os casos de uso.
class MoneyViewModel extends Notifier<MoneyState> {
  @override
  MoneyState build() {
    final money = ref.watch(moneyNowProvider);
    if (money == null) return const MoneyLoading();
    return MoneyReady(
      money: money,
      readOnly: !ref.watch(ledgerUplinkProvider).isPaired,
    );
  }

  /// Guarda o saldo que a pessoa viu no banco.
  Future<void> informBalance(int cents) =>
      ref.read(moneyServiceProvider).informBalance(Money.fromCents(cents));
}

/// O ViewModel de Meu dinheiro. Descartado ao fechar a tela.
final NotifierProvider<MoneyViewModel, MoneyState> moneyViewModelProvider =
    NotifierProvider.autoDispose(MoneyViewModel.new);
