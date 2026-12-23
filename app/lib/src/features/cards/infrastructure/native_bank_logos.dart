import 'package:cajui/src/features/cards/application/bank_logos.dart';
import 'package:flutter/services.dart';

/// As marcas pelo canal `app.cajui/bank-logos` do Android.
final class NativeBankLogos implements BankLogos {
  /// Cria a porta sobre o canal.
  const new({this._channel = const MethodChannel('app.cajui/bank-logos')});

  final MethodChannel _channel;

  @override
  Future<Uint8List?> iconOf(List<String> packages) async {
    try {
      return await _channel.invokeMethod<Uint8List>('icon', packages);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      // Aparelho sem o canal: as iniciais do banco continuam valendo.
      return null;
    }
  }
}
