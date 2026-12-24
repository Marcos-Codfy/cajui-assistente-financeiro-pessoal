import 'package:domain/src/card/card_statement_line.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// A fatura que ainda vai fechar de um cartão, para a aba "Cartões".
@immutable
final class ExportStatement {
  /// Cria a fatura do cartão [card] com as linhas [lines].
  const new({required this.card, required this.lines});

  /// O nome do cartão.
  final String card;

  /// As compras e parcelas.
  final List<CardStatementLine> lines;

  /// O total até agora.
  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.amount);
}
