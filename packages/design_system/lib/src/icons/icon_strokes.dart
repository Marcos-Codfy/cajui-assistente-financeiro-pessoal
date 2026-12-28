import 'dart:math' as math;
import 'dart:ui';

// Desenhos de ícone que não cabiam no arquivo do `CajuiIconData` (limite de
// 300 linhas): mesma grade de 24 × 24, mesmo traço. Interno ao design
// system — o que se exporta é o ícone, não o desenho.

/// Repete todo mês: duas setas num círculo (as assinaturas).
void drawRepeat(Path p) {
  p
    ..addArc(Rect.fromCircle(center: const Offset(12, 12), radius: 7), 0.6, 4.6)
    ..moveTo(19.2, 5.2)
    ..lineTo(18.6, 9.4)
    ..lineTo(14.6, 8.4);
}

/// Sem rede: o sinal de wi-fi riscado.
void drawOffline(Path p) {
  p
    ..addArc(
      Rect.fromCircle(center: const Offset(12, 18), radius: 11),
      -math.pi * 0.78,
      math.pi * 0.56,
    )
    ..addArc(
      Rect.fromCircle(center: const Offset(12, 18), radius: 6.5),
      -math.pi * 0.78,
      math.pi * 0.56,
    )
    ..moveTo(12, 18)
    ..lineTo(12, 18.1)
    ..moveTo(4, 4)
    ..lineTo(20, 20);
}

/// Engrenagem: os ajustes. Um anel com oito dentes curtos, para não se
/// confundir com o filtro de lista (27/11/2026).
void drawGear(Path p) {
  const center = Offset(12, 12);
  p
    ..addOval(Rect.fromCircle(center: center, radius: 3))
    ..addOval(Rect.fromCircle(center: center, radius: 6.5));
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4;
    final dx = math.cos(angle);
    final dy = math.sin(angle);
    p
      ..moveTo(12 + dx * 6.5, 12 + dy * 6.5)
      ..lineTo(12 + dx * 9, 12 + dy * 9);
  }
}

/// Lupa: buscar. Um círculo e o cabo na diagonal de baixo.
void drawSearch(Path p) {
  p
    ..addOval(Rect.fromCircle(center: const Offset(10.5, 10.5), radius: 6.5))
    ..moveTo(15.2, 15.2)
    ..lineTo(20, 20);
}

/// Olho: os valores estão à vista. O mesmo desenho do olho do widget.
void drawEye(Path p) {
  _drawEyeLids(p);
  p.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3));
}

/// Olho riscado: os valores estão escondidos.
void drawEyeOff(Path p) {
  _drawEyeLids(p);
  p
    ..moveTo(4, 4)
    ..lineTo(20, 20);
}

void _drawEyeLids(Path p) {
  p
    ..moveTo(2, 12)
    ..cubicTo(4.5, 7, 8, 5, 12, 5)
    ..cubicTo(16, 5, 19.5, 7, 22, 12)
    ..cubicTo(19.5, 17, 16, 19, 12, 19)
    ..cubicTo(8, 19, 4.5, 17, 2, 12)
    ..close();
}

/// Conversa por voz: cinco barras de onda sonora, a do meio mais alta.
void drawVoiceWave(Path p) {
  const heights = [4.0, 10.0, 16.0, 10.0, 4.0];
  for (final (index, height) in heights.indexed) {
    final x = 4.0 + index * 4;
    p
      ..moveTo(x, 12 - height / 2)
      ..lineTo(x, 12 + height / 2);
  }
}

/// Parar: o quadrado de cantos arredondados, como nos tocadores.
void drawStop(Path p) => p.addRRect(
  RRect.fromRectAndRadius(
    const Rect.fromLTWH(6, 6, 12, 12),
    const Radius.circular(2.5),
  ),
);

/// Informação: o "i" num círculo.
void drawInfo(Path p) {
  p
    ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9))
    ..moveTo(12, 11)
    ..lineTo(12, 16.5)
    ..moveTo(12, 7.6)
    ..lineTo(12, 7.7);
}

/// Uma moldura com o sol e o morro: o "foto" que todo celular desenha.
void drawImage(Path p) {
  _roundedBox(p, _box(3, 4.5, 18, 15));
  p
    ..addOval(Rect.fromCircle(center: const Offset(8.5, 9.5), radius: 1.6))
    ..moveTo(3.5, 17.5)
    ..lineTo(9, 12.5)
    ..lineTo(13, 16)
    ..lineTo(15.5, 13.8)
    ..lineTo(20.5, 18);
}

/// Corpo da câmera com a saliência do visor e a lente no meio: o gesto de
/// fotografar, sem parecer o ícone de uma rede social.
void drawCamera(Path p) {
  p
    ..addRRect(
      RRect.fromRectAndRadius(_box(2.5, 7, 19, 13), const Radius.circular(3)),
    )
    ..moveTo(8.5, 7)
    ..lineTo(9.8, 4.5)
    ..lineTo(14.2, 4.5)
    ..lineTo(15.5, 7)
    ..addOval(Rect.fromCircle(center: const Offset(12, 13.5), radius: 3.6));
}

/// Cápsula do microfone, o arco que o abraça e o pé: a forma que todo mundo
/// já reconhece, no mesmo traço dos outros.
void drawMicrophone(Path p) {
  p
    ..addRRect(
      RRect.fromRectAndRadius(_box(9, 2.5, 6, 11), const Radius.circular(3)),
    )
    ..addArc(
      Rect.fromCircle(center: const Offset(12, 12), radius: 5),
      0,
      math.pi,
    );
  _line(p, 12, 17, 12, 20.5);
  _line(p, 8.5, 20.5, 15.5, 20.5);
}

/// Menos: o traço do meio do "mais", na mesma largura.
void drawMinus(Path p) => _line(p, 5, 12, 19, 12);

/// Lápis na diagonal, com a ponta embaixo à esquerda.
void drawPencil(Path p) {
  p
    ..moveTo(4, 20)
    ..lineTo(5, 15.5)
    ..lineTo(15.5, 5)
    ..lineTo(19, 8.5)
    ..lineTo(8.5, 19)
    ..close();
  _line(p, 13, 7.5, 16.5, 11);
}

/// Lixeira: a tampa com a alça, o balde e dois riscos.
void drawTrash(Path p) {
  _line(p, 4, 7, 20, 7);
  p
    ..moveTo(9, 7)
    ..lineTo(9, 4)
    ..lineTo(15, 4)
    ..lineTo(15, 7)
    ..moveTo(6, 7)
    ..lineTo(7, 20.5)
    ..lineTo(17, 20.5)
    ..lineTo(18, 7);
  _line(p, 10.5, 11, 10.5, 16.5);
  _line(p, 13.5, 11, 13.5, 16.5);
}

/// Celular com uma onda de cada lado.
void drawVibrate(Path p) {
  _roundedBox(p, _box(8, 4, 8, 16), 2);
  _line(p, 4.5, 9, 4.5, 15);
  _line(p, 19.5, 9, 19.5, 15);
}

/// Dois círculos e o centro: o que se quer juntar.
void drawTarget(Path p) {
  const center = Offset(12, 12);
  for (final radius in const [8.5, 4.5, 0.6]) {
    p.addOval(Rect.fromCircle(center: center, radius: radius));
  }
}

/// Haste com a ponta para cima.
void drawArrowUp(Path p) {
  _line(p, 12, 19.5, 12, 4.5);
  p
    ..moveTo(5.5, 11)
    ..lineTo(12, 4.5)
    ..lineTo(18.5, 11);
}

/// A ponta para baixo de quem abre uma lista.
void drawChevronDown(Path p) => p
  ..moveTo(5, 9)
  ..lineTo(12, 16)
  ..lineTo(19, 9);

/// Sino: a cúpula, a aba e o badalo.
void drawBell(Path p) => p
  ..moveTo(4, 17)
  ..lineTo(20, 17)
  ..moveTo(6, 17)
  ..lineTo(6, 11)
  ..arcToPoint(const Offset(18, 11), radius: const Radius.circular(6))
  ..lineTo(18, 17)
  ..moveTo(12, 5)
  ..lineTo(12, 3)
  ..moveTo(10, 20)
  ..quadraticBezierTo(12, 22, 14, 20);

Rect _box(double l, double t, double w, double h) => Rect.fromLTWH(l, t, w, h);

void _line(Path p, double x1, double y1, double x2, double y2) => p
  ..moveTo(x1, y1)
  ..lineTo(x2, y2);

void _roundedBox(Path p, Rect rect, [double radius = 3]) =>
    p.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
