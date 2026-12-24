import 'dart:typed_data';

import 'package:cajui/src/features/cards/application/bank_app_packages.dart';
import 'package:cajui/src/features/cards/application/no_bank_logos.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Quem entrega a marca de um banco: o ícone do app dele, quando está
/// instalado neste aparelho.
abstract interface class BankLogos {
  /// O ícone, em PNG, do primeiro dos [packages] instalado; nulo sem nenhum.
  Future<Uint8List?> iconOf(List<String> packages);
}

/// A porta das marcas; a composição liga o aparelho de verdade.
final bankLogosProvider = Provider<BankLogos>((ref) => const NoBankLogos());

/// A marca do banco de cada cor de cartão, pronta para desenhar.
final FutureProviderFamily<ImageProvider?, CajuiCardSkin> bankLogoProvider =
    FutureProvider.family((ref, skin) async {
      final packages = BankAppPackages.of(skin);
      if (packages.isEmpty) return null;
      final png = await ref.watch(bankLogosProvider).iconOf(packages);
      return png == null ? null : MemoryImage(png);
    });
