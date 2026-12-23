import 'package:cajui/src/core/navigation/navigation_providers.dart';
import 'package:cajui/src/core/navigation/scene_navigator.dart';
import 'package:cajui/src/features/money/presentation/money/money_page.dart';
import 'package:cajui/src/features/money/presentation/pay/pay_page.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Para onde levam as telas do saldo real (ADR-031, ADR-034).
final class MoneyCoordinator {
  /// Cria o coordinator sobre o navegador de cenas.
  const new(this._navigator);

  final SceneNavigator _navigator;

  /// Meu dinheiro: o saldo e o que falta pagar.
  Future<void> openMoney() => _navigator.push<void>(const MoneyPage());

  /// Dizer que [item] foi pago.
  Future<void> openPay(Obligation item) =>
      _navigator.push<void>(PayPage(item: item));
}

/// O coordinator do saldo real.
final moneyCoordinatorProvider = Provider<MoneyCoordinator>(
  (ref) => MoneyCoordinator(ref.watch(sceneNavigatorProvider)),
);
