import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';

import 'fake_uplink.dart';

/// Um servidor de mentira que demora quando o teste manda, ou que está sem
/// rede: é com ele que se vê se a pergunta espera a sincronização.
final class SlowUplink extends FakeUplink {
  /// Cria o servidor, com o envio silencioso ligado.
  new() {
    session = true;
  }

  Completer<void>? _gate;

  /// Sem rede: toda sincronização falha.
  bool offline = false;

  /// Quantas sincronizações começaram.
  int runs = 0;

  /// As próximas sincronizações param no meio até [release].
  void hold() => _gate = Completer<void>();

  /// Solta a sincronização parada.
  void release() {
    _gate?.complete();
    _gate = null;
  }

  @override
  Future<(RemoteEntries, ErrorCode?)> remoteEntries() async {
    runs++;
    final (entries, _) = await super.remoteEntries();
    await _gate?.future;
    return (entries, offline ? ErrorCode.net01 : null);
  }
}
