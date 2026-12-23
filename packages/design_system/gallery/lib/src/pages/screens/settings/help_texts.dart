import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A tela "Como o Cajui conta" da réplica: os mesmos assuntos do app, com
/// os mesmos exemplos inventados.
abstract final class HelpTexts {
  /// Os assuntos, na ordem em que a pessoa encontra os números no Painel.
  static const topics = [
    (
      'Meu saldo',
      'O dinheiro que há na conta: o saldo que você informou do banco, mais o '
          'que entrou, menos o que você já pagou. Conta cadastrada não sai '
          'do saldo; ela só sai quando você diz que pagou.',
    ),
    (
      'Falta pagar',
      'As contas fixas, assinaturas, parcelas, faturas e o dízimo do mês que '
          'você ainda não marcou como pagos.',
    ),
    (
      'Depois de pagar tudo',
      'Meu saldo menos o que falta pagar. O salário que ainda não caiu '
          'aparece à parte, sem entrar na conta.',
    ),
    (
      'Gasto e previsto',
      'Em Meu mês, cada categoria mostra o que você já gastou e, ao lado, o '
          'previsto. O previsto nunca é descontado do saldo.',
    ),
    (
      'Vale alimentação',
      'É outra moeda. Ele paga mercado e alimentação, tem saldo próprio e '
          'nunca se soma ao dinheiro. Compra dividida entre vale e Pix conta '
          'cada parte na sua moeda.',
    ),
    (
      'Cartão de crédito',
      'Cartão é forma de pagamento, não despesa. A compra conta pelo que foi '
          'comprado, e a fatura é só a soma do que foi comprado no cartão.',
    ),
    (
      'Sincronização',
      'O que você lança fica guardado no celular na hora e sobe para o '
          'servidor quando há conexão. O aviso no alto do Início diz quando '
          'foi a última vez.',
    ),
  ];

  /// A tela, com o assunto [open] já aberto.
  static List<Widget> screen(BuildContext context, {String? open}) {
    final theme = CajuiTheme.of(context);
    final muted = theme.typography.body.copyWith(
      color: theme.colors.text.muted,
    );
    return [
      Text(
        'O que é cada número do app. Os valores dos exemplos são inventados.',
        style: muted,
      ),
      const SizedBox(height: CajuiSpacing.lg),
      for (final (title, text) in topics)
        CajuiDisclosure(
          title: title,
          initiallyOpen: title == open,
          children: [Text(text, style: muted)],
        ),
    ];
  }
}
