import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';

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

  /// O saldo do vale que a pessoa anotou: parte dos R$ 600,00 do mês já foi
  /// no mercado.
  static const int voucherBalance = 21480;

  static String _brl(int cents) => BrlFormatter.format(cents);

  /// As portas do Painel. [outOfPocket] e [income] vão para o ladrilho do
  /// Meu mês; [entries] é quantos lançamentos o mês tem; sem [voucher], a
  /// linha do vale some, como some no app para quem não tem.
  static List<Widget> of({
    int income = HomeNumbers.income,
    int outOfPocket = HomeNumbers.outOfPocket,
    int entries = 47,
    bool voucher = true,
    bool debts = true,
  }) => [
    CajuiTileGrid(
      children: [
        _door(CajuiIconData.receipt, 'Lançamentos', _entries(entries)),
        _door(
          CajuiIconData.calendar,
          'Meu mês',
          'Renda ${_brl(income)} · gastos ${_brl(outOfPocket)}',
        ),
        _door(CajuiIconData.card, 'Cartões', 'Limite usado no mês'),
        _door(
          CajuiIconData.debt,
          'Dívidas',
          debts ? 'Ainda devo ${_brl(owed)}' : 'Nenhuma dívida cadastrada',
        ),
      ],
    ),
    const SizedBox(height: CajuiSpacing.sm),
    CajuiDisclosure(
      title: 'Mais',
      children: _more(voucher: voucher),
    ),
  ];

  static String _entries(int count) => switch (count) {
    0 => 'Nenhum este mês',
    1 => '1 este mês',
    _ => '$count este mês',
  };

  static Widget _door(CajuiIconData icon, String title, String subtitle) =>
      CajuiTile(icon: icon, title: title, subtitle: subtitle, onPressed: () {});

  /// Minhas contas, o vale e o mês a mês, e a planilha por último.
  static List<Widget> _more({required bool voucher}) => [
    _row('Minhas contas', 'Renda, contas do mês e o dízimo'),
    if (voucher)
      _row(
        'Vale alimentação',
        'Saldo de ${_brl(voucherBalance)} · conferir com a operadora',
      ),
    _row('Mês a mês', 'Quanto entrou, saiu e sobrou em cada mês'),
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
  }) => CajuiListRow(
    title: title,
    subtitle: subtitle,
    trailing: CajuiIcon(icon),
    semanticLabel: title,
    onPressed: () {},
  );
}
