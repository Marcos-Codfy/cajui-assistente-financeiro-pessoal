import 'package:design_system/src/components/credit_card/cajui_card_skin.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_bank_palette.dart';
import 'package:flutter/widgets.dart';

/// A marca do banco: uma plaquinha branca com as iniciais, na cor dele.
///
/// O pacote não traz logotipo, porque marca pertence ao dono dela. Se o app
/// tiver uma imagem, entrega em [logo] na hora de desenhar; enquanto ela não
/// chega, ou se falhar, ficam as iniciais. Cor sem banco mostra o ícone de
/// cartão.
class CajuiBankMark extends StatelessWidget {
  /// Cria a marca de [skin], com [size] de lado.
  const new({
    required this.skin,
    this.logo,
    this.size = 36,
    this.semanticLabel,
    super.key,
  });

  /// O banco, pela cor escolhida para o cartão.
  final CajuiCardSkin skin;

  /// A imagem que o app fornece em tempo de execução.
  final ImageProvider? logo;

  /// O lado da plaquinha.
  final double size;

  /// O nome para o leitor de tela. Sem ele a marca é enfeite e fica calada:
  /// quase sempre o nome do cartão está escrito logo ao lado.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel;
    final plate = _plate(context);
    if (label == null) return ExcludeSemantics(child: plate);
    return Semantics(
      image: true,
      label: label,
      excludeSemantics: true,
      child: plate,
    );
  }

  Widget _plate(BuildContext context) => Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: CajuiBankPalette.plate,
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final image = logo;
    if (image == null) return _initials(context);
    return Image(
      image: image,
      width: size,
      height: size,
      fit: BoxFit.contain,
      // A imagem vem de fora e pode demorar: as iniciais seguram o lugar.
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? _initials(context) : child,
      errorBuilder: (context, _, _) => _initials(context),
    );
  }

  /// As letras acompanham a plaquinha, e não a fonte do sistema: são um
  /// desenho, e com 200% de fonte sairiam para fora dela.
  Widget _initials(BuildContext context) {
    final initials = skin.monogram;
    final ink = inkOf(skin);
    if (initials == null) {
      return Center(
        child: CajuiIcon(CajuiIconData.card, size: size * 0.6, color: ink),
      );
    }
    return Center(
      child: Text(
        initials,
        textScaler: TextScaler.noScaling,
        style: CajuiTheme.of(context).typography.bodyStrong.copyWith(
          color: ink,
          fontSize: size * 0.44,
          height: 1,
          letterSpacing: -size * 0.018,
          fontVariations: const [FontVariation('wght', 750)],
        ),
      ),
    );
  }

  /// A cor das iniciais: a do banco, escurecida até se ler no branco. O
  /// amarelo precisa de muito mais tinta que o roxo.
  static Color inkOf(CajuiCardSkin skin) {
    const dark = CajuiBankPalette.darkInk;
    final light = skin.inkOn == dark;
    return Color.lerp(skin.top ?? dark, dark, light ? 0.7 : 0.3)!;
  }
}
