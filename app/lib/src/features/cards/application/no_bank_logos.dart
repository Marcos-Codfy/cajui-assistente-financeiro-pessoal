import 'dart:typed_data';

import 'package:cajui/src/features/cards/application/bank_logos.dart';

/// Sem marca nenhuma: a web e os testes ficam com as iniciais do banco.
final class NoBankLogos implements BankLogos {
  /// Cria a porta vazia.
  const new();

  @override
  Future<Uint8List?> iconOf(List<String> packages) async => null;
}
