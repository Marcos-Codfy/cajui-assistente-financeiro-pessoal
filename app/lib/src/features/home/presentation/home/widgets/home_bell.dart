import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/home/presentation/home_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O sino do Painel, com quantos avisos esperam. Só existe quando há algum:
/// botão que abre uma lista vazia não serve para nada.
class HomeBell extends StatelessWidget {
  /// Cria o sino com [count] avisos.
  const new({required this.count, super.key});

  /// Quantos avisos esperam.
  final int count;

  @override
  Widget build(BuildContext context) => CajuiIconButton(
    icon: CajuiIconData.bell,
    semanticLabel: count == 1 ? 'Ver 1 aviso' : 'Ver $count avisos',
    caption: 'Avisos',
    badge: count,
    onPressed: () =>
        unawaited(context.coordinator(homeCoordinatorProvider).openNotices()),
  );
}
