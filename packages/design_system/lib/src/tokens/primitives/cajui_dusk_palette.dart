import 'dart:ui' show Color;

/// O fim de tarde do cerrado, para o orbe da conversa por voz: o sol baixo
/// atravessando o capim dourado do Jalapão. Aprovado pelo dono em 06/12/2026
/// ("Pôr do sol no Jalapão").
///
/// O orbe é luz, não superfície: as quatro cores não carregam texto e não
/// entram na auditoria de contraste.
abstract final class CajuiDuskPalette {
  /// O fundo da tarde que cai: um vinho quase marrom, nas sombras do orbe.
  static const deep = Color(0xFF33171C);

  /// A terracota da marca, o corpo do orbe.
  static const mid = Color(0xFFB5401F);

  /// O capim dourado, nos fios e no halo.
  static const gold = Color(0xFFE8A33D);

  /// O sol: o miolo aceso e a borda iluminada.
  static const light = Color(0xFFFFE3A3);

  /// O fundo da tela de conversa, a noite que chega.
  static const night = Color(0xFF120C0A);
}
