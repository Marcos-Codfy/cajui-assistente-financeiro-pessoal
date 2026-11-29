import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_date_section.dart';
import 'package:gallery/src/pages/screens/capture/capture_sample.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';

/// Os campos da conferência: os mesmos do lançamento à mão, na ordem da
/// lembrança — quanto, o quê, de que tipo, por onde, quando.
///
/// A conferência no app é o próprio formulário de lançar, já preenchido:
/// por isso os rótulos, as dicas e as legendas são as dele, palavra por
/// palavra.
class CaptureFields extends StatelessWidget {
  /// Cria os campos preenchidos com [sample].
  const new(this.sample, {super.key});

  /// O comprovante lido.
  final CaptureSample sample;

  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// Sem categoria, o app decide pelo nome do lugar: a legenda diz isso para
  /// ninguém achar que o campo é obrigatório.
  String get _categoryHelper => sample.category == null
      ? 'Sem escolher, vai pelo nome do lugar — ou em Outros'
      : 'Entra nos gastos variáveis do mês';

  String? get _methodHelper => switch (sample.method) {
    null => 'Sem escolher, vai como Pix',
    'Vale alimentação' =>
      'Vale alimentação do mês: ${BrlFormatter.format(HomeNumbers.voucher)}',
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._what(),
        _gap,
        ..._payment(),
        _gap,
        CaptureDateSection(otherDay: sample.otherDay),
        // Respiro no fim, como no app: o último campo não para colado no
        // botão de baixo.
        const SizedBox(height: CajuiSpacing.xxl),
      ],
    );
  }

  /// O "o quê": valor, descrição e categoria.
  List<Widget> _what() => [
    CajuiAmountField(
      key: ValueKey(('valor', sample.cents)),
      label: 'Valor',
      initialCents: sample.cents,
      onChanged: (_) {},
    ),
    _gap,
    SampleTextField(
      label: 'O que foi',
      text: sample.description,
      hint: 'Mercado, ônibus, farmácia',
    ),
    _gap,
    CajuiSelectField(
      label: 'Categoria',
      value: sample.category,
      helper: _categoryHelper,
      onPressed: () {},
    ),
  ];

  /// "Por onde foi pago" e o "Dividir pagamento", que só acende com uma
  /// forma escolhida: dividir pede a primeira.
  List<Widget> _payment() => [
    CajuiSelectField(
      label: 'Por onde foi pago',
      value: sample.method,
      helper: _methodHelper,
      onPressed: () {},
    ),
    const SizedBox(height: CajuiSpacing.sm),
    Align(
      alignment: Alignment.centerLeft,
      child: CajuiButton(
        label: 'Dividir pagamento',
        variant: CajuiButtonVariant.ghost,
        size: CajuiButtonSize.compact,
        onPressed: sample.method == null ? null : () {},
      ),
    ),
  ];
}
