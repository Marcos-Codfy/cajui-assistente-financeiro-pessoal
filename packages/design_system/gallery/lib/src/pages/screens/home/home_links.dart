import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// As portas do Painel para o resto do app, as mesmas abas da planilha do
/// dono: as quatro mais usadas em grade e o resto guardado no "Mais", como
/// no app — oito linhas seguidas pediam rolagem até "Cartões". Sem título
/// de seção: os números de cima já dizem do que se trata.
///
/// Os textos são os do app; os números, os do mês de [HomeNumbers].
abstract final class HomeLinks {
  /// O que as dívidas somam: 16 parcelas de R$ 212,00 do empréstimo e 6 de
  /// R$ 150,00 da geladeira, as mesmas da tela de dívidas.
  static const int owed = 429200;

  static String _brl(int cents) => BrlFormatter.format(cents);

  /// As portas do Painel. [wentOut] e [income] vão para o ladrilho do
  /// Meu mês; [entries] é quantos lançamentos o mês tem; sem [voucher], a
  /// linha do vale some, como some no app para quem não tem.
  static List<Widget> of({
    int income = HomeNumbers.income,
    int wentOut = HomeNumbers.wentOut,
    int entries = 47,
    bool voucher = true,
    bool debts = true,
  }) => [
    CajuiTileGrid(
      children: _doors(
        income: income,
        wentOut: wentOut,
        entries: entries,
        debts: debts,
      ),
    ),
    const SizedBox(height: CajuiSpacing.sm),
    CajuiDisclosure(
      title: 'Mais',
      children: _more(voucher: voucher),
    ),
  ];

  /// As quatro portas da grade, cada uma com a tela que abre.
  static List<Widget> _doors({
    required int income,
    required int wentOut,
    required int entries,
    required bool debts,
  }) => [
    _door(
      CajuiIconData.receipt,
      'Lançamentos',
      _entries(entries),
      DemoRoute.entries,
    ),
    _door(
      CajuiIconData.calendar,
      'Meu mês',
      'Entrou ${_brl(income)} · saiu ${_brl(wentOut)}',
      DemoRoute.month,
    ),
    _door(
      CajuiIconData.card,
      'Cartões',
      'Limite usado no mês',
      DemoRoute.cards,
    ),
    _door(CajuiIconData.debt, 'Dívidas', _owes(debts), DemoRoute.debts),
  ];

  static String _owes(bool debts) =>
      debts ? 'Ainda devo ${_brl(owed)}' : 'Nenhuma dívida cadastrada';

  static String _entries(int count) => switch (count) {
    0 => 'Nenhum este mês',
    1 => '1 este mês',
    _ => '$count este mês',
  };

  static Widget _door(
    CajuiIconData icon,
    String title,
    String subtitle,
    DemoRoute route,
  ) => Builder(
    builder: (context) => CajuiTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onPressed: DemoNav.to(context, route),
    ),
  );

  /// O acompanhamento: o relatório, as metas e as anotações da Juju.
  static List<Widget> get _coach => [
    _row(
      'Relatório',
      'A semana e o mês, e o que mudou',
      route: DemoRoute.report,
    ),
    _row(
      'Metas',
      'O que estou juntando e quanto falta',
      route: DemoRoute.goals,
    ),
    _row(
      'O que a Juju sabe',
      'Combinados e lembranças, para conferir ou apagar',
      route: DemoRoute.notes,
    ),
  ];

  /// O acompanhamento, minhas contas, o vale, o mês a mês e a planilha.
  static List<Widget> _more({required bool voucher}) => [
    ..._coach,
    _row(
      'Minhas contas',
      'Renda, contas do mês e o dízimo',
      route: DemoRoute.myBills,
    ),
    if (voucher)
      _row(
        'Vale alimentação',
        'Saldo de ${_brl(HomeNumbers.voucherBalance)} · conferir com a operadora',
        route: DemoRoute.voucher,
      ),
    _row(
      'Mês a mês',
      'Quanto entrou, saiu e sobrou em cada mês',
      route: DemoRoute.history,
    ),
    _spreadsheet,
  ];

  /// A planilha não abre tela, vai direto para o compartilhar: por isso o
  /// ícone é o de compartilhar, e não a seta das outras portas (RN-1090).
  static Widget get _spreadsheet => _row(
    'Planilha do mês',
    'Leva outubro para o Excel ou o Planilhas Google',
    icon: CajuiIconData.share,
  );

  static Widget _row(
    String title,
    String subtitle, {
    CajuiIconData icon = CajuiIconData.chevronRight,
    DemoRoute? route,
  }) => Builder(
    // A planilha não tem [route]: vai para o compartilhar do Android.
    builder: (context) => CajuiListRow(
      title: title,
      subtitle: subtitle,
      trailing: CajuiIcon(icon),
      semanticLabel: title,
      onPressed: route == null ? () {} : DemoNav.to(context, route),
    ),
  );
}
