import 'dart:async';

import 'package:cajui/src/features/budget/application/salary_actions.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um salário do mês, com "Caiu" ou "Desfazer".
class SalaryTile extends ConsumerWidget {
  /// Cria a linha de [salary].
  const new(this.salary, {required this.readOnly, super.key});

  /// O salário.
  final SalaryOfMonth salary;

  /// Consulta pela web: mostra, mas não grava (RN-906).
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arrived = salary.hasArrived;
    final feedback = CajuiFeedbackScope.of(context);
    final actions = ref.read(salaryActionsProvider);
    return CajuiBillRow(
      title: salary.source.name,
      subtitle: arrived
          ? 'caiu dia ${salary.receipt!.receivedOn.day}'
          : 'esperado dia ${salary.expectedOn.day} · ainda não conta no saldo',
      cents: salary.amount.cents,
      status: arrived ? CajuiBillStatus.paid : CajuiBillStatus.open,
      actionLabel: switch (arrived) {
        _ when readOnly => null,
        true => 'Desfazer',
        false => 'Caiu',
      },
      onAction: () {
        arrived ? feedback.undone() : feedback.saved();
        unawaited(arrived ? actions.undo(salary) : actions.arrived(salary));
      },
    );
  }
}
