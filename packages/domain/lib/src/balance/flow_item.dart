import 'package:domain/src/balance/flow_group.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Um pedaço de uma saída: quanto foi para cada grupo.
typedef FlowPart = ({FlowGroup group, String name, Money amount});

/// Uma linha da conta do mês: dinheiro que entrou ou que saiu (RN-1161).
@immutable
final class FlowItem {
  /// Cria a linha. Na entrada, [parts] fica vazio.
  const new({
    required this.name,
    required this.amount,
    required this.on,
    this.parts = const [],
  });

  /// De quem veio ou para onde foi.
  final String name;

  /// O valor, sempre positivo: o lado da conta diz se entrou ou saiu.
  final Money amount;

  /// O dia.
  final LocalDate on;

  /// Como a saída se divide entre os grupos. A soma é o próprio [amount].
  final List<FlowPart> parts;
}
