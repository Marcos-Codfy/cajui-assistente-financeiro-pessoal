import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/shell/gallery_section.dart';
import 'package:gallery/src/shell/gallery_specimen.dart';
import 'package:gallery/src/shell/gallery_specimens.dart';

/// Os efeitos que respondem a uma ação: pagar, escolher uma fatia, contar
/// parcelas, trocar a cor do cartão. Cada um conta o que aconteceu, e nenhum
/// atrasa a ação: ela já valeu quando a animação começa.
class ActionEffects extends StatefulWidget {
  /// Cria a seção.
  const new({super.key});

  @override
  State<ActionEffects> createState() => _ActionEffectsState();
}

class _ActionEffectsState extends State<ActionEffects> {
  static const double _width = 340;
  static const _total = 10;

  bool _paid = false;
  bool _toast = false;
  int? _slice;
  int _done = 6;
  CajuiCardSkin _skin = CajuiCardSkin.nubank;

  void _pay() => setState(() {
    _paid = !_paid;
    _toast = _paid;
  });

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Resposta a uma ação',
    description:
        'A ação vale na hora, e o efeito só mostra o que mudou. No nível '
        'reduzido, cada um já aparece no estado final.',
    child: GallerySpecimens(
      children: [_seal(), _ring(), _progress(), _colors()],
    ),
  );

  /// O selo pula, o certo se desenha, e o aviso sobe com o fio do tempo.
  Widget _seal() => GallerySpecimen(
    state: 'Conta paga · selo em 420 ms, aviso em 260 ms',
    width: _width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiBillRow(
          title: 'Internet',
          subtitle: _paid ? 'paga' : 'vence dia 15',
          cents: 9990,
          status: _paid ? CajuiBillStatus.paid : CajuiBillStatus.open,
          actionLabel: _paid ? 'Desfazer' : 'Paguei',
          onAction: _pay,
        ),
        if (_toast)
          CajuiToast(
            message: 'Internet: paga',
            actionLabel: 'Desfazer',
            onAction: _pay,
            onDismiss: () => setState(() => _toast = false),
          ),
      ],
    ),
  );

  Widget _ring() => GallerySpecimen(
    state: 'Fatia escolhida · 260 ms, com mola',
    width: _width,
    child: Builder(
      builder: (context) {
        final colors = CajuiTheme.of(context).colors;
        return CajuiRingChart(
          total: 420000,
          centerLabel: 'Entrou no mês',
          selected: _slice,
          onSelected: (index) => setState(() => _slice = index),
          slices: [
            CajuiRingSlice(
              label: 'Já saiu',
              cents: 212300,
              color: colors.brand.accent,
            ),
            CajuiRingSlice(
              label: 'Saldo do mês',
              cents: 207700,
              color: colors.intent.positive,
            ),
          ],
        );
      },
    ),
  );

  /// Segurar o mais ou o menos faz o número correr, e o anel acompanha.
  Widget _progress() => GallerySpecimen(
    state: 'Parcelas · anel em 600 ms, número que corre ao segurar',
    width: _width,
    child: Column(
      children: [
        CajuiProgressRing(done: _done, total: _total, size: 160),
        const SizedBox(height: CajuiSpacing.lg),
        CajuiStepper(
          label: 'Parcelas pagas',
          value: _done,
          max: _total,
          onChanged: (done) => setState(() => _done = done),
        ),
      ],
    ),
  );

  Widget _colors() => GallerySpecimen(
    state: 'Cor escolhida · anel em 180 ms',
    width: _width,
    child: CajuiCardSkinPicker(
      selected: _skin,
      onChanged: (skin) => setState(() => _skin = skin),
    ),
  );
}
