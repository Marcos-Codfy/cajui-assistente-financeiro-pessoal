import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A consulta pela web antes de o servidor ter o mês (ADR-013).
///
/// O celular manda tudo sozinho (ADR-020); se não chegou, foi agora. O
/// botão relê o que o servidor tem **sem perder a chave**, que fica no
/// navegador.
class WebEmptyView extends StatelessWidget {
  /// Cria o vazio da consulta; [onReload] pede de novo ao servidor.
  const new({required this.onReload, super.key});

  /// Relê o que o servidor tem.
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) => CajuiEmptyState(
    illustration: const CajuiHeroFruit(),
    title: 'Ainda não chegou nada deste mês',
    message:
        'O celular manda os lançamentos sozinho assim que você lança. Se '
        'acabou de lançar, atualize.',
    action: CajuiNoticeAction(label: 'Atualizar', onPressed: onReload),
  );
}
