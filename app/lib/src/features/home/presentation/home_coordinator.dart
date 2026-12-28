import 'package:cajui/src/core/navigation/navigation_providers.dart';
import 'package:cajui/src/core/navigation/scene_navigator.dart';
import 'package:cajui/src/features/home/presentation/home/home_notices_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Para onde leva o Painel, além das telas das outras áreas (ADR-031).
final class HomeCoordinator {
  /// Cria o coordinator sobre o navegador de cenas.
  const new(this._navigator);

  final SceneNavigator _navigator;

  /// Os avisos, por cima dos números.
  Future<void> openNotices() =>
      _navigator.pushSheet<void>(const HomeNoticesSheet());
}

/// O coordinator do Painel.
final homeCoordinatorProvider = Provider<HomeCoordinator>(
  (ref) => HomeCoordinator(ref.watch(sceneNavigatorProvider)),
);
