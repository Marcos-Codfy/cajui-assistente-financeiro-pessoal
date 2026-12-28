import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Uma tela do app com um painel por cima, dentro do aparelho da vitrine: o
/// painel de verdade cobriria a gallery inteira. Tocar fora fecha.
class SheetOver extends StatefulWidget {
  /// Cria a tela [screen] com o painel [sheet], aberto desde o começo se
  /// [open].
  const new({
    required this.screen,
    required this.sheet,
    this.open = true,
    super.key,
  });

  /// A tela; recebe como abrir o painel.
  final Widget Function(VoidCallback show) screen;

  /// O painel; recebe como fechá-lo.
  final Widget Function(VoidCallback close) sheet;

  /// Se já começa aberto.
  final bool open;

  @override
  State<SheetOver> createState() => _SheetOverState();
}

class _SheetOverState extends State<SheetOver> {
  late bool _open = widget.open;

  void _set({required bool open}) => setState(() => _open = open);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.screen(() => _set(open: true)),
      if (_open) ...[
        GestureDetector(
          onTap: () => _set(open: false),
          child: ColoredBox(color: CajuiTheme.of(context).colors.surface.scrim),
        ),
        widget.sheet(() => _set(open: false)),
      ],
    ],
  );
}
