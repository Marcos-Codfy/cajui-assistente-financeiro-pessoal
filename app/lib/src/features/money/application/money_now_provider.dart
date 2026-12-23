import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O dinheiro de hoje, a partir do livro em vigor; nulo enquanto ele abre.
/// O Painel, a tela Meu dinheiro, o widget e a Juju leem daqui.
final moneyNowProvider = Provider<MoneyNow?>(
  (ref) => ref.watch(financesProvider)?.moneyOn(ref.watch(todayProvider)),
);
