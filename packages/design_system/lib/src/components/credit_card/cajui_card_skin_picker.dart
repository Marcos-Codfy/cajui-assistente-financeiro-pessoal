import 'dart:ui' show PointerDeviceKind;

import 'package:design_system/src/components/credit_card/cajui_card_skin.dart';
import 'package:design_system/src/components/credit_card/card_skin_tile.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// A cor do cartão, escolhida vendo a cor: os bancos primeiro, cada um com a
/// marca, e depois as cores do Cajuí, todos com o nome embaixo.
///
/// São duas linhas que rolam de lado. Em grade aberta, a lista empurrava o
/// resto do formulário para fora da tela do celular. Ao abrir, a cor
/// escolhida já aparece à vista.
class CajuiCardSkinPicker extends StatefulWidget {
  /// Cria o seletor com [selected] escolhido.
  const new({
    required this.selected,
    required this.onChanged,
    this.logoOf,
    super.key,
  });

  /// O tom escolhido.
  final CajuiCardSkin selected;

  /// Avisa o tom tocado.
  final ValueChanged<CajuiCardSkin> onChanged;

  /// O logo de cada banco, quando o app tem um; nulo deixa as iniciais.
  final ImageProvider? Function(CajuiCardSkin skin)? logoOf;

  /// A ordem na tela: a cor de quem ainda não escolheu e, logo depois, os
  /// bancos, que é o que se procura ao cadastrar um cartão.
  static final List<CajuiCardSkin> order = [
    CajuiCardSkin.cajui,
    ...CajuiCardSkin.values.where((skin) => skin.isBank),
    ...CajuiCardSkin.values.where(
      (skin) => !skin.isBank && skin != CajuiCardSkin.cajui,
    ),
  ];

  @override
  State<CajuiCardSkinPicker> createState() => _CajuiCardSkinPickerState();
}

class _CajuiCardSkinPickerState extends State<CajuiCardSkinPicker> {
  final Map<CajuiCardSkin, GlobalKey> _keys = {
    for (final skin in CajuiCardSkin.values) skin: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(CajuiCardSkinPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    // A escolha também pode vir de fora: o app reconhece o banco pelo nome.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  /// Traz a escolhida para a vista rolando só esta faixa. O
  /// `Scrollable.ensureVisible` rolaria também a tela em volta, tirando do
  /// lugar o campo em que a pessoa está digitando.
  void _reveal() {
    final tile = _keys[widget.selected]?.currentContext;
    if (!mounted || tile == null) return;
    final box = tile.findRenderObject();
    final position = Scrollable.maybeOf(tile)?.position;
    if (box == null || position == null) return;
    for (final edge in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      position.ensureVisible(box, alignmentPolicy: edge);
    }
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    // No computador, arrastar com o mouse também rola: sem isso as cores do
    // fim só seriam alcançadas por quem tem roda lateral.
    behavior: ScrollConfiguration.of(context).copyWith(
      scrollbars: false,
      dragDevices: PointerDeviceKind.values.toSet(),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.md,
        children: [_row(0), _row(1)],
      ),
    ),
  );

  /// Uma das duas linhas. A leitura é em coluna — em cima, embaixo, próxima
  /// coluna —, para os primeiros da lista ficarem todos à esquerda.
  Widget _row(int line) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: CajuiSpacing.xs,
    children: [
      for (final (index, skin) in CajuiCardSkinPicker.order.indexed)
        if (index.isEven == (line == 0)) _tile(skin),
    ],
  );

  Widget _tile(CajuiCardSkin skin) => CardSkinTile(
    key: _keys[skin],
    skin: skin,
    logo: widget.logoOf?.call(skin),
    selected: skin == widget.selected,
    onPressed: () => widget.onChanged(skin),
  );
}
