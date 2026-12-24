import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Um mês do histórico: o que entrou, o que saiu, o que ainda deve e o que
/// puxou a mudança em relação ao mês anterior.
typedef HistoryMonth = ({
  String name,
  int cameIn,
  int wentOut,
  int owed,
  String? reason,
});

/// O "Mês a mês" do app: o saldo de cada mês em barras, a frase que compara o
/// escolhido com o anterior e quantos seguidos fecharam no positivo.
class HistoryView extends StatefulWidget {
  /// Cria a tela de [months], do mais novo ao mais antigo.
  const new(this.months, {super.key});

  /// Os meses.
  final List<HistoryMonth> months;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  int _chosen = 0;

  static String _brl(int cents) => BrlFormatter.format(cents);

  static int _balance(HistoryMonth month) => month.cameIn - month.wentOut;

  static String _flow(HistoryMonth month) =>
      'Entrou ${_brl(month.cameIn)} · saiu ${_brl(month.wentOut)}';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _chart(),
      const SizedBox(height: CajuiSpacing.lg),
      _feedback(),
      const CajuiListRow(
        leading: CajuiIcon(CajuiIconData.check),
        title: '1 mês no positivo',
        subtitle: 'Faltam 2 meses para a meta de três seguidos.',
      ),
      const CajuiSectionTitle('Todos os meses'),
      for (final (index, month) in widget.months.indexed)
        _row(month, current: index == 0),
    ],
  );

  Widget _chart() {
    final last = widget.months.length - 1;
    return CajuiBarChart(
      semanticLabel: 'Mês a mês: o saldo de cada um',
      selected: last - _chosen,
      onSelected: (index) => setState(() => _chosen = last - index),
      bars: [
        for (final month in widget.months.reversed)
          CajuiChartBar(
            label: month.name.substring(0, 3),
            title: month.name,
            cents: _balance(month),
            note: _balance(month) < 0 ? 'Saldo negativo' : 'Saldo',
          ),
      ],
    );
  }

  Widget _feedback() {
    final month = widget.months[_chosen];
    return CajuiNotice(
      intent: _balance(month) < 0
          ? CajuiNoticeIntent.attention
          : CajuiNoticeIntent.info,
      what: _headline(month),
      meaning: [_flow(month), ?month.reason].join('\n'),
    );
  }

  /// Melhor ou pior que o mês anterior, sempre com o valor.
  String _headline(HistoryMonth month) {
    if (_chosen == 0) return 'O mês está correndo.';
    if (_chosen == widget.months.length - 1) {
      return 'É o primeiro mês registrado.';
    }
    final before = widget.months[_chosen + 1];
    final change = _balance(month) - _balance(before);
    final name = before.name.split(' ').first;
    return change < 0
        ? '${_brl(-change)} abaixo de $name.'
        : '${_brl(change)} acima de $name.';
  }

  static Widget _row(HistoryMonth month, {required bool current}) {
    final balance = _balance(month);
    final owed = month.owed > 0 ? ' · devo ${_brl(month.owed)}' : '';
    return CajuiListRow(
      title: current ? '${month.name} · até agora' : month.name,
      subtitle: '${_flow(month)}$owed',
      trailing: CajuiAmountText(
        balance,
        tone: balance < 0
            ? CajuiAmountTone.shortfall
            : CajuiAmountTone.positive,
      ),
    );
  }
}
