import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

Widget _sized(Widget child) => SizedBox(width: 340, child: child);

/// O exemplo vivo: "Paguei" enche o selo, e "Desfazer" o esvazia.
class _LiveBill extends StatefulWidget {
  const new();

  @override
  State<_LiveBill> createState() => _LiveBillState();
}

class _LiveBillState extends State<_LiveBill> {
  bool _paid = false;

  @override
  Widget build(BuildContext context) => CajuiBillRow(
    title: 'Aluguel',
    subtitle: _paid ? 'paga' : 'vence dia 10',
    cents: 110000,
    status: _paid ? CajuiBillStatus.paid : CajuiBillStatus.open,
    actionLabel: _paid ? 'Desfazer' : 'Paguei',
    onAction: () => setState(() => _paid = !_paid),
    onPressed: _paid ? null : () {},
  );
}

DocSpecimen _status(String label, CajuiBillStatus status, String subtitle) => (
  label: label,
  api: 'status: CajuiBillStatus.${status.name}',
  builder: (_) => _sized(
    CajuiBillRow(
      title: 'Internet',
      subtitle: subtitle,
      cents: 9990,
      status: status,
      actionLabel: status == CajuiBillStatus.paid ? 'Desfazer' : 'Paguei',
      onAction: () {},
    ),
  ),
);

/// A conta a pagar, com o botão que diz "paguei".
final ComponentDoc billRowDoc = ComponentDoc(
  name: 'Conta a pagar',
  api: 'CajuiBillRow',
  summary:
      'Uma conta com o botão que muda o estado dela. Quando a conta é paga, '
      'o selo dá um pulo e o "certo" se desenha dentro dele; o botão vira '
      '"Desfazer". Tocar na linha abre a conta.',
  exampleWidth: 360,
  example: (_) => const _LiveBill(),
  useWhen: const [
    'Para listas de contas em que a pessoa diz, uma a uma, o que já pagou.',
  ],
  avoidWhen: const [
    'Para só mostrar as datas do mês: use a linha do tempo (CajuiTimeline).',
    'Para uma linha que só abre outra tela: use a linha de lista (CajuiListRow).',
  ],
  variants: [
    _status('Em aberto', CajuiBillStatus.open, 'vence dia 15'),
    _status('Vencida', CajuiBillStatus.late, 'venceu dia 15'),
    _status('Paga', CajuiBillStatus.paid, 'paga'),
  ],
  states: [
    (
      label: 'Linha tocável',
      api: 'onPressed',
      builder: (_) => _sized(
        CajuiBillRow(
          title: 'Internet',
          subtitle: 'vence dia 15',
          cents: 9990,
          status: CajuiBillStatus.open,
          actionLabel: 'Paguei',
          onAction: () {},
          onPressed: () {},
        ),
      ),
    ),
    (
      label: 'Só leitura',
      api: 'actionLabel: null',
      builder: (_) => _sized(
        const CajuiBillRow(
          title: 'Internet',
          subtitle: 'vence dia 15',
          cents: 9990,
          status: CajuiBillStatus.open,
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'title',
      type: 'String',
      byDefault: null,
      meaning: 'O nome da conta.',
    ),
    (
      name: 'subtitle',
      type: 'String',
      byDefault: null,
      meaning: 'Quando vence e como está, em palavras.',
    ),
    (
      name: 'cents',
      type: 'int',
      byDefault: null,
      meaning: 'O valor, em centavos.',
    ),
    (
      name: 'status',
      type: 'CajuiBillStatus',
      byDefault: null,
      meaning: 'open, late ou paid.',
    ),
    (
      name: 'actionLabel',
      type: 'String?',
      byDefault: 'null',
      meaning: 'O texto do botão. Nulo esconde o botão.',
    ),
    (
      name: 'onAction',
      type: 'VoidCallback?',
      byDefault: 'null',
      meaning: 'Chamado ao tocar no botão.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: 'null',
      meaning: 'Chamado ao tocar na linha, fora do botão. Abre a conta.',
    ),
  ],
  code: '''
CajuiBillRow(
  title: bill.name,
  subtitle: bill.whenText,
  cents: bill.cents,
  status: bill.isPaid ? CajuiBillStatus.paid : CajuiBillStatus.open,
  actionLabel: bill.isPaid ? 'Desfazer' : 'Paguei',
  onAction: () => onPay(bill),
  onPressed: () => onOpen(bill),
)''',
  accessibility: const [
    'O subtítulo diz o estado em palavras; a cor do selo é só reforço.',
    'O valor fica embaixo do nome para a linha caber com a letra ampliada.',
    'A linha e o botão são dois alvos separados, cada um com o seu nome.',
    'Com o movimento reduzido, o selo troca de estado sem animação.',
  ],
  rules: const [
    (
      good: 'Ofereça "Desfazer" na conta paga.',
      bad: 'Fazer a conta sumir da tela ao ser paga, sem volta.',
    ),
  ],
);
