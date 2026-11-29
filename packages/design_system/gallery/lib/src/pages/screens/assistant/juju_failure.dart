import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Uma pergunta que falhou, como o app a mostra na conversa: o texto do
/// catálogo inteiro num aviso só, com no máximo a saída que faz sentido
/// numa conversa — a que tem "de novo" —, e o "Lançar pela conferência"
/// quando a frase era um gasto (RN-1091).
///
/// Sem código embaixo: erro de IA e de rede não se pesquisa pelo código.
class JujuFailure extends StatelessWidget {
  /// Cria a falha com o texto [message] do catálogo.
  const new(this.message, {this.retry, this.capture = true, super.key});

  /// O texto do catálogo, já preenchido, no contexto do assistente.
  final String message;

  /// A saída "Perguntar de novo" ou "Tentar de novo", quando o catálogo
  /// tem uma.
  final String? retry;

  /// Se a frase conta um gasto: a conferência funciona sem a IA.
  final bool capture;

  @override
  Widget build(BuildContext context) {
    final again = retry;
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CajuiNotice(
            what: message,
            primaryAction: again == null
                ? null
                : CajuiNoticeAction(label: again, onPressed: () {}),
          ),
          if (capture)
            Padding(
              padding: const EdgeInsets.only(top: CajuiSpacing.sm),
              child: CajuiButton(
                label: 'Lançar pela conferência',
                icon: CajuiIconData.receipt,
                variant: CajuiButtonVariant.secondary,
                onPressed: () {},
              ),
            ),
        ],
      ),
    );
  }
}
