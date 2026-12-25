import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// O relatório de um mês com o livro de agora (RN-1205); nulo enquanto ele
/// abre.
final ProviderFamily<MonthReport?, BudgetMonth> monthReportProvider = Provider
    .autoDispose
    .family<MonthReport?, BudgetMonth>((ref, month) {
      final finances = ref.watch(financesProvider);
      if (finances == null) return null;
      return MonthReport.of(finances, month, today: ref.watch(todayProvider));
    });
