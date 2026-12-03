import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/settings/presentation/settings_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A linha de Ajustes que abre os nomes da casa (RN-1070).
///
/// Diz em uma frase o que a lista muda. Fica num arquivo só dela, como a
/// das notificações: os Ajustes vão mudar de lugar, e ela vai junto. Quem
/// decide se ela aparece — na consulta pela web não aparece, porque a web
/// só lê (RN-906) — e quantos nomes há é o ViewModel dos Ajustes.
class HouseholdNamesRow extends StatelessWidget {
  /// Cria a linha para [count] nomes guardados.
  const new({required this.count, super.key});

  /// Quantos nomes da casa estão guardados.
  final int count;

  @override
  Widget build(BuildContext context) => CajuiListRow(
    title: 'Nomes da casa',
    subtitle: switch (count) {
      0 => 'Para Pix entre contas da casa não contar como gasto',
      1 => '1 nome: Pix entre contas da casa não conta como gasto',
      _ => '$count nomes: Pix entre contas da casa não conta como gasto',
    },
    trailing: const CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: 'Nomes da casa, abrir',
    onPressed: () =>
        context.coordinator(settingsCoordinatorProvider).openHouseholdNames(),
  );
}
