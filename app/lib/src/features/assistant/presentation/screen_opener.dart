import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/coach/presentation/coach_coordinator.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:cajui/src/features/money/presentation/money_coordinator.dart';
import 'package:cajui/src/features/settings/presentation/settings_coordinator.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Leva à tela que a Juju indicou (RN-1207), pelos mesmos caminhos dos
/// botões do app.
abstract final class ScreenOpener {
  /// O nome no botão que abre [screen].
  static String labelOf(AppScreen screen) => switch (screen) {
    AppScreen.month => 'Abrir Meu mês',
    AppScreen.history => 'Abrir os meses fechados',
    AppScreen.money => 'Abrir Meu dinheiro',
    AppScreen.bills => 'Abrir Minhas contas',
    AppScreen.voucher => 'Abrir o vale',
    AppScreen.entries => 'Abrir os lançamentos',
    AppScreen.cards => 'Abrir os cartões',
    AppScreen.statement => 'Abrir a fatura',
    AppScreen.debts => 'Abrir as dívidas',
    AppScreen.debt => 'Abrir a dívida',
    AppScreen.goals => 'Abrir as metas',
    AppScreen.notes => 'Abrir as anotações',
    AppScreen.report => 'Abrir o relatório',
    AppScreen.settings => 'Abrir os Ajustes',
    AppScreen.noticeHealth => 'Abrir a leitura das notificações',
    AppScreen.accessKey => 'Abrir a chave de acesso',
    AppScreen.jujuVoice => 'Abrir a voz da Juju',
    AppScreen.help => 'Abrir a ajuda',
  };

  /// Abre a tela de [piece].
  static Future<void> open(BuildContext context, ScreenPiece piece) =>
      switch (piece.screen) {
        AppScreen.month ||
        AppScreen.history ||
        AppScreen.bills ||
        AppScreen.voucher => _budget(context, piece.screen),
        AppScreen.settings ||
        AppScreen.noticeHealth ||
        AppScreen.accessKey ||
        AppScreen.help => _settings(context, piece.screen),
        AppScreen.goals ||
        AppScreen.notes ||
        AppScreen.report => _coach(context, piece.screen),
        AppScreen.money =>
          context.coordinator(moneyCoordinatorProvider).openMoney(),
        AppScreen.entries =>
          context.coordinator(ledgerCoordinatorProvider).openEntries(),
        AppScreen.jujuVoice =>
          context.coordinator(assistantCoordinatorProvider).openJujuVoice(),
        AppScreen.cards || AppScreen.statement => _cards(context, piece.itemId),
        AppScreen.debts || AppScreen.debt => _debts(context, piece.itemId),
      };

  static Future<void> _budget(BuildContext context, AppScreen screen) {
    final budget = context.coordinator(budgetCoordinatorProvider);
    return switch (screen) {
      AppScreen.history => budget.openMonthHistory(),
      AppScreen.bills => budget.openMyBills(),
      AppScreen.voucher => budget.openVoucher(),
      _ => budget.openMonth(),
    };
  }

  static Future<void> _settings(BuildContext context, AppScreen screen) {
    final settings = context.coordinator(settingsCoordinatorProvider);
    return switch (screen) {
      AppScreen.noticeHealth => settings.openNoticeHealth(),
      AppScreen.accessKey => settings.openHouseholdKey(),
      AppScreen.help => settings.openHelp(),
      _ => settings.openSettings(),
    };
  }

  static Future<void> _coach(BuildContext context, AppScreen screen) {
    final coach = context.coordinator(coachCoordinatorProvider);
    return switch (screen) {
      AppScreen.goals => coach.openGoals(),
      AppScreen.notes => coach.openNotes(),
      _ => coach.openReport(),
    };
  }

  /// A fatura do cartão pedido. Um cartão que ainda não desceu para este
  /// aparelho abre a carteira, em vez de não abrir nada.
  static Future<void> _cards(BuildContext context, String? id) {
    final cards = context.coordinator(cardsCoordinatorProvider);
    final book = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(ledgerProvider).value;
    final card = book?.activeCards.where((each) => each.id == id).firstOrNull;
    return card == null ? cards.openCards() : cards.openStatement(card);
  }

  static Future<void> _debts(BuildContext context, String? id) {
    final debts = context.coordinator(debtsCoordinatorProvider);
    return id == null ? debts.openDebts() : debts.openDebt(id);
  }
}
