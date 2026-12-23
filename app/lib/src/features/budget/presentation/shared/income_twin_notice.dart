import 'package:cajui/src/core/format/date_labels.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O aviso de que o mesmo valor já entrou por perto (RN-222), antes de somar
/// de novo. Vale para o recebimento digitado e para o do comprovante.
class IncomeTwinNotice extends StatelessWidget {
  /// Cria o aviso sobre [twin], o recebimento já registrado.
  const new(this.twin, {super.key});

  /// O recebimento parecido.
  final IncomeReceipt twin;

  @override
  Widget build(BuildContext context) => CajuiNotice(
    what: 'Esse valor já foi registrado.',
    meaning:
        '${MoneyFormat.brl(twin.amount)} em '
        '${DateLabels.short(twin.receivedOn)}. Se for o mesmo dinheiro, não '
        'registre de novo.',
  );
}
