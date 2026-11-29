import 'package:flutter/widgets.dart';
import 'package:gallery/src/app/gallery_app.dart';

/// Ponto de entrada da gallery, o sample navegável do design system.
///
/// A árvore de acessibilidade não nasce ligada aqui, ao contrário da web do
/// app (RNF-WEB-03): refazê-la a cada quadro era mais da metade do custo da
/// rolagem, e a gallery é para ser vista fluida, até numa chamada de vídeo
/// (decisão do dono, 29/11/2026). Quem usa leitor de tela continua podendo
/// ligá-la pelo botão "Enable accessibility" que o Flutter põe na página.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GalleryApp());
}
