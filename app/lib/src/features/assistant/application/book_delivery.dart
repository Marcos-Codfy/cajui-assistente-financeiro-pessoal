import 'dart:async';

import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/quiet_sync.dart';
import 'package:cajui/src/features/ledger/application/sync_status.dart';
import 'package:cajui/src/features/ledger/application/sync_status_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Decide se a pergunta à Juju precisa esperar o livro subir.
///
/// Toda pergunta esperava uma sincronização inteira, com meio segundo no
/// caso comum e mais de cinco no pior, quase sempre à toa. Agora só espera
/// quando há lançamento daqui que o servidor ainda não tem: responder sem
/// ele daria número velho. Sem nada pendente, a pergunta sai na hora e a
/// sincronização acontece por trás.
final class BookDelivery {
  /// Começa a acompanhar o livro e a sincronização.
  ///
  /// Escuta pelo contêiner, e não pelo `ref`: a escuta do `ref` pausa quando
  /// ninguém olha a conversa, e é com ela fechada que se lança.
  new(this._ref) {
    final status = _ref.read(syncStatusProvider);
    final settled = !status.running && !status.failing;
    if (settled && status.lastOkAt != null) _onServer = _book;
    final watching = _ref.container.listen(syncStatusProvider, _onStatus);
    _ref.onDispose(watching.close);
  }

  final Ref _ref;

  /// O livro que o servidor tem por inteiro; `null` enquanto não se sabe.
  LedgerBook? _onServer;

  /// O livro de quando a sincronização de agora começou.
  LedgerBook? _atStart;

  /// O livro mudou no meio da última sincronização: pelo que desceu, ou por
  /// um lançamento que vai na próxima. Na dúvida, espera a próxima.
  bool _changedMeanwhile = false;

  LedgerBook? get _book => _ref.read(ledgerProvider).value;

  QuietSync get _sync => _ref.read(ledgerProvider.notifier).quietSync;

  /// Se há algo daqui que o servidor talvez não tenha. Quem só consulta pela
  /// web lê o livro do próprio servidor, e nunca deve nada.
  bool get isPending =>
      _ref.read(ledgerUplinkProvider).isPaired &&
      _book != null &&
      !identical(_book, _onServer);

  /// Deixa o servidor em dia com o que foi lançado aqui. Volta na hora
  /// quando não falta nada, e então traz por trás o que o outro celular fez.
  ///
  /// Falha não interrompe: sem rede, quem diz é a própria pergunta.
  Future<void> deliver() async {
    final book = _book;
    if (book == null || !_ref.read(ledgerUplinkProvider).isPaired) return;
    final running = _ref.read(syncStatusProvider).running;
    if (isPending) {
      // Com uma sincronização no ar, o lançamento já está nela ou na fila:
      // pedir outra seria esperar duas vezes.
      await (running ? _sync.settled : _sync.request(book));
      return;
    }
    if (_changedMeanwhile) await _sync.settled;
    if (!running) unawaited(_sync.request(book));
  }

  /// Adianta a entrega enquanto a pessoa ainda fala. Sem nada pendente, não
  /// faz nada: abrir uma sincronização agora só faria a pergunta esperar.
  void start() {
    if (isPending) unawaited(deliver());
  }

  void _onStatus(SyncStatus? before, SyncStatus now) {
    if (now.running) {
      _atStart = _book;
      return;
    }
    if (now.failing) {
      // O que foi lançado no meio da anterior ia nesta, que não chegou.
      if (_changedMeanwhile) _onServer = null;
      return;
    }
    _changedMeanwhile = !identical(_book, _atStart);
    _onServer = _book;
  }
}

/// A entrega do livro ao servidor antes da pergunta.
final bookDeliveryProvider = Provider<BookDelivery>(BookDelivery.new);
