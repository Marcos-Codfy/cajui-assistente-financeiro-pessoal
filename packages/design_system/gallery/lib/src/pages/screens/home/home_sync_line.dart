import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A linha discreta do alto do Painel que diz se o servidor tem tudo, como
/// o selo de sincronização do app.
///
/// Sem rede, no Painel, não é tela de erro: os números continuam à vista e
/// só esta linha muda, dizendo de quando eles são — o número pode ser de
/// horas atrás, e quem o lê precisa saber.
class HomeSyncLine extends StatelessWidget {
  /// Cria a linha; com [failing], o servidor não respondeu.
  const new({this.failing = false, super.key});

  /// Se a última conversa com o servidor falhou.
  final bool failing;

  /// A hora inventada da última sincronização, no formato do app.
  static const _at = 'às 14h32';

  /// A frase da linha, a mesma que o app escreve.
  String get words => failing
      ? 'Sem conexão com o servidor · atualizado $_at · o que você lançar '
            'sobe depois'
      : 'Sincronizado $_at';

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final faint = theme.colors.text.faint;
    return Semantics(
      label: '$words. Toque para sincronizar agora',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
        child: Row(
          spacing: CajuiSpacing.xs,
          children: [
            CajuiIcon(
              failing ? CajuiIconData.offline : CajuiIconData.check,
              size: 16,
              color: faint,
            ),
            Flexible(
              child: Text(
                words,
                style: theme.typography.caption.copyWith(color: faint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
