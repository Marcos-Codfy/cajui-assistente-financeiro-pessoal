import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/sample_calendar.dart';

/// Como o parcelamento fica, enquanto se digita: quanto falta e quando acaba.
/// É a mesma prévia na compra parcelada e na dívida.
class InstallmentsPreview extends StatelessWidget {
  /// Cria a prévia de [left] parcelas de [cents], de [total] ao todo.
  /// [firstIn] é em quantos meses vem a próxima.
  const new({
    required this.cents,
    required this.left,
    required this.total,
    this.firstIn = 0,
    super.key,
  });

  /// O valor de cada parcela. Zero pede o valor.
  final int cents;

  /// Quantas faltam.
  final int left;

  /// Quantas são ao todo.
  final int total;

  /// Em quantos meses vem a próxima: zero é neste.
  final int firstIn;

  @override
  Widget build(BuildContext context) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: _what,
    meaning: cents == 0 || left == 0
        ? null
        : 'Termina em ${SampleCalendar.after(firstIn + left - 1)}.',
  );

  String get _what {
    final amount = BrlFormatter.format(cents * left);
    if (cents == 0) return 'Digite o valor para ver quando termina.';
    return switch (left) {
      0 => 'Todas as parcelas já foram pagas.',
      1 => 'Falta 1 parcela: $amount',
      _ => 'Faltam $left de $total: $amount',
    };
  }
}
