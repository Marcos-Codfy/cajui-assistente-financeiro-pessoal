import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// O comprovante que não é despesa: pagamento de fatura, ou dinheiro entre
/// contas da própria pessoa (RN-756, RN-759). Lançar contaria o mesmo
/// dinheiro duas vezes, e a tela diz isso.
///
/// Na fatura, a saída é a tela do cartão: é lá que se vê qual fatura está
/// aberta. Quando só a IA achou que não era compra, o título vira pergunta
/// e "É uma despesa" fica à mão (RN-757).
class NotAnExpenseScreen extends StatelessWidget {
  /// Cria a tela; [cards] são os cartões, com [card] escolhido.
  const new({
    required this.cardPayment,
    required this.read,
    this.inDoubt = false,
    this.cards = const [],
    this.card,
    super.key,
  });

  /// Se é pagamento de fatura; senão, é entre contas suas.
  final bool cardPayment;

  /// O que foi lido: "Li R$ 1.280,00, ontem. ".
  final String read;

  /// Se a leitura não teve certeza do tipo do documento.
  final bool inDoubt;

  /// Os cartões oferecidos, quando há mais de um.
  final List<String> cards;

  /// O cartão escolhido.
  final String? card;

  String get _title {
    final title = cardPayment ? 'Pagamento de fatura' : 'Entre contas suas';
    return inDoubt ? '$title?' : title;
  }

  String get _text {
    final doubt = inDoubt ? 'Li isto assim, mas não tenho certeza. ' : '';
    final why = cardPayment
        ? 'Pagamento de fatura não é despesa: as compras do cartão já '
              'contaram quando foram feitas. Lançar de novo contaria o mesmo '
              'dinheiro duas vezes.'
        : 'Dinheiro que vai de uma conta sua para outra não é gasto nem '
              'renda. Não precisa lançar.';
    return '$doubt$read$why';
  }

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return MockScreen(
      back: true,
      title: _title,
      footer: _footer(),
      children: [
        Text(
          _text,
          style: theme.typography.body.copyWith(color: theme.colors.text.muted),
        ),
        if (cardPayment && cards.length > 1) ...[
          const SizedBox(height: CajuiSpacing.lg),
          Wrap(
            spacing: CajuiSpacing.sm,
            runSpacing: CajuiSpacing.sm,
            children: [
              for (final name in cards)
                CajuiChip(
                  label: name,
                  selected: name == card,
                  onSelected: (_) {},
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// Com o cartão escolhido, abrir a fatura é a saída principal; sem ela,
  /// "Não lançar" é. "É uma despesa" fica discreto quando a leitura teve
  /// certeza.
  Widget _footer() {
    final canOpen = cardPayment && card != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canOpen) _openStatement,
        CajuiButton(
          label: 'Não lançar',
          variant: canOpen
              ? CajuiButtonVariant.secondary
              : CajuiButtonVariant.primary,
          expand: true,
          onPressed: () {},
        ),
        CajuiButton(
          label: 'É uma despesa',
          variant: inDoubt
              ? CajuiButtonVariant.secondary
              : CajuiButtonVariant.ghost,
          expand: true,
          onPressed: () {},
        ),
      ],
    );
  }

  /// A fatura abre na tela do cartão: é lá que se vê qual está aberta.
  static final Widget _openStatement = Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
    child: CajuiButton(
      label: 'Ver a fatura e registrar o pagamento',
      expand: true,
      onPressed: () {},
    ),
  );
}
