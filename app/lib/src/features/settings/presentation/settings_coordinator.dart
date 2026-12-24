import 'package:cajui/src/core/navigation/navigation_providers.dart';
import 'package:cajui/src/core/navigation/scene_navigator.dart';
import 'package:cajui/src/features/auth/presentation/household_key/household_key_page.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_page.dart';
import 'package:cajui/src/features/settings/presentation/help/help_page.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_page.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Para onde levam os Ajustes (ADR-031).
final class SettingsCoordinator {
  /// Cria o coordinator sobre o navegador de cenas.
  const new(this._navigator);

  final SceneNavigator _navigator;

  /// Os Ajustes.
  Future<void> openSettings() => _navigator.push<void>(const SettingsPage());

  /// Os nomes da casa.
  Future<void> openHouseholdNames() =>
      _navigator.push<void>(const HouseholdNamesPage());

  /// "Como o Cajui conta": o que é cada número.
  Future<void> openHelp() => _navigator.push<void>(const HelpPage());

  /// "Leitura das notificações": se a leitura está ligada e o diário dela
  /// (BL-134).
  Future<void> openNoticeHealth() =>
      _navigator.push<void>(const NoticeHealthPage());

  /// A chave de acesso, para entrar na consulta pela web de outro computador.
  Future<void> openHouseholdKey() =>
      _navigator.push<void>(const HouseholdKeyPage());
}

/// O coordinator dos Ajustes.
final settingsCoordinatorProvider = Provider<SettingsCoordinator>(
  (ref) => SettingsCoordinator(ref.watch(sceneNavigatorProvider)),
);
