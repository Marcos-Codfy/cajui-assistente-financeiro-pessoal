import 'package:gallery/src/pages/screens/assistant/assistant_page.dart';
import 'package:gallery/src/pages/screens/coach/coach_page.dart';
import 'package:gallery/src/pages/screens/debts/debts_page.dart';
import 'package:gallery/src/pages/screens/entries/entries_page.dart';
import 'package:gallery/src/pages/screens/home/home_page.dart';
import 'package:gallery/src/pages/screens/money/money_page.dart';
import 'package:gallery/src/pages/screens/month/month_page.dart';
import 'package:gallery/src/pages/screens/new_spend/new_spend_page.dart';
import 'package:gallery/src/pages/screens/settings/settings_page.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/statement_page.dart';

/// Qual réplica o celular da Visão geral mostra em cada [DemoRoute].
///
/// As telas são as mesmas da vitrine de estados, achadas pelo nome do
/// estado: uma tela nova na gallery não precisa ser copiada para cá, e o
/// teste reprova um nome que deixou de existir.
abstract final class DemoScreens {
  /// O estado de cada tela, pela página e pelo nome no seletor.
  static final Map<DemoRoute, (List<ScreenVariant> Function(), String)>
  _states = {
    DemoRoute.juju: (AssistantPage.variants, 'Com conversa'),
    DemoRoute.panel: (HomePage.variants, 'Com dados'),
    DemoRoute.settings: (SettingsPage.variants, 'No celular'),
    DemoRoute.help: (SettingsPage.variants, 'Como o Cajui conta'),
    DemoRoute.accessKey: (SettingsPage.variants, 'Chave escondida'),
    DemoRoute.entries: (EntriesPage.variants, 'Lista do mês'),
    DemoRoute.entriesSearch: (EntriesPage.variants, 'Busca aberta'),
    DemoRoute.entryDetail: (EntriesPage.variants, 'Detalhe do lançamento'),
    DemoRoute.entryCancel: (EntriesPage.variants, 'Cancelar armado'),
    DemoRoute.reversal: (EntriesPage.variants, 'Registrar estorno'),
    DemoRoute.newSpend: (NewSpendPage.variants, 'Em branco'),
    DemoRoute.editSpend: (
      NewSpendPage.variants,
      'Preenchido pelo gasto de sempre',
    ),
    DemoRoute.income: (MonthPage.variants, 'Recebi em dinheiro'),
    DemoRoute.money: (MoneyPage.variants, 'Com dados'),
    DemoRoute.payBill: (MoneyPage.variants, 'Paguei'),
    DemoRoute.report: (CoachPage.variants, 'Relatório da semana'),
    DemoRoute.goals: (CoachPage.variants, 'Metas'),
    DemoRoute.notes: (CoachPage.variants, 'O que a Juju sabe'),
    DemoRoute.month: (MonthPage.variants, 'Com dados'),
    DemoRoute.monthStatement: (MonthPage.variants, 'A conta'),
    DemoRoute.myBills: (MonthPage.variants, 'Minhas contas'),
    DemoRoute.salary: (MonthPage.variants, 'Salário'),
    DemoRoute.newSalary: (MonthPage.variants, 'Novo salário'),
    DemoRoute.voucherMonth: (MonthPage.variants, 'Vale do mês'),
    DemoRoute.voucher: (MonthPage.variants, 'Saldo do vale'),
    DemoRoute.history: (MonthPage.variants, 'Mês a mês'),
    DemoRoute.cards: (StatementPage.variants, 'Lista de cartões'),
    DemoRoute.newCard: (StatementPage.variants, 'Cadastrar cartão'),
    DemoRoute.editCard: (StatementPage.variants, 'Corrigir cartão'),
    DemoRoute.statement: (StatementPage.variants, 'Com dados'),
    DemoRoute.payment: (StatementPage.variants, 'Pagamento da fatura'),
    DemoRoute.newInstallment: (StatementPage.variants, 'Incluir parcela'),
    DemoRoute.editInstallment: (StatementPage.variants, 'Corrigir parcela'),
    DemoRoute.debts: (DebtsPage.variants, 'Com dívidas'),
    DemoRoute.debtDetail: (DebtsPage.variants, 'Uma dívida por inteiro'),
    DemoRoute.paidDebt: (DebtsPage.variants, 'Dívida quitada'),
    DemoRoute.newDebt: (DebtsPage.variants, 'Cadastrar dívida'),
    DemoRoute.editDebt: (DebtsPage.variants, 'Corrigir dívida'),
  };

  /// A réplica de [route]. Lança erro se o estado sumiu da página: é o que
  /// o teste pega antes de a gallery ir para o ar.
  static ScreenVariant of(DemoRoute route) {
    final (variants, label) = _states[route]!;
    return variants().firstWhere(
      (variant) => variant.label == label,
      orElse: () => throw StateError('Sem o estado "$label" para $route'),
    );
  }

  /// As abas da barra do pé: trocar de aba começa a pilha de novo.
  static bool isTab(DemoRoute route) =>
      route == DemoRoute.juju || route == DemoRoute.panel;
}
