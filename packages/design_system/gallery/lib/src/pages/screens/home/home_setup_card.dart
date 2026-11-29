import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// "Primeiros passos": o que falta configurar, cada linha levando ao lugar,
/// como no app. Não é aviso, é atalho: some quando não falta nada ou quando
/// a pessoa toca em "Agora não" — o que falta continua nos Ajustes.
class HomeSetupCard extends StatelessWidget {
  /// Cria o cartão com os quatro passos de quem acabou de instalar.
  const new({super.key});

  /// Título, frase e ícone de cada passo, nas palavras do app.
  static const List<(String, String, CajuiIconData)> _steps = [
    (
      'Cadastre os nomes da casa',
      'Para o Pix entre vocês não contar como gasto',
      CajuiIconData.wallet,
    ),
    (
      'Lance pelas notificações do banco',
      'O Cajui lê o aviso do banco e lança sozinho',
      CajuiIconData.receipt,
    ),
    (
      'Ponha o Cajui na tela inicial',
      'A sobra do mês à vista, sem abrir o app',
      CajuiIconData.chart,
    ),
    (
      'Informe o limite dos cartões',
      'Para ver quanto do limite já foi usado',
      CajuiIconData.card,
    ),
  ];

  static Widget _row((String, String, CajuiIconData) step) {
    final (title, subtitle, icon) = step;
    return CajuiListRow(
      title: title,
      subtitle: subtitle,
      leading: CajuiIcon(icon),
      trailing: const CajuiIcon(CajuiIconData.chevronRight),
      semanticLabel: title,
      onPressed: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.xl),
      child: CajuiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CajuiSectionTitle('Primeiros passos'),
            for (final step in _steps) _row(step),
            Align(
              alignment: Alignment.centerRight,
              child: CajuiButton(
                label: 'Agora não',
                variant: CajuiButtonVariant.ghost,
                size: CajuiButtonSize.compact,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}
