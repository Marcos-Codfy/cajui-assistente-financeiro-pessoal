import 'dart:async';

import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O dia de hoje, que vira sozinho com o app aberto.
///
/// O Android mantém o app vivo por dias. Lido uma vez, o dia ficava
/// parado: o Início mostrava o mês passado, a Juju falava de ontem e o
/// widget expirava sem ser refeito. Agora o dia é conferido na virada da
/// meia-noite e quando o app volta à frente.
///
/// Antes era um relógio de minuto em minuto, que acordava o processador
/// 1.440 vezes por dia até com o app no fundo (BL-136). Um só despertador
/// por dia faz o mesmo.
class TodayController extends Notifier<LocalDate> {
  /// A folga depois da meia-noite: o relógio do aparelho pode acordar um
  /// pouco antes da hora marcada.
  static const Duration slack = Duration(seconds: 5);

  Timer? _timer;

  @override
  LocalDate build() {
    ref.onDispose(() => _timer?.cancel());
    _scheduleMidnight();
    return ref.watch(clockProvider).today();
  }

  /// Confere o dia; se virou, quem depende dele é refeito.
  void check() {
    final day = ref.read(clockProvider).today();
    if (day != state) state = day;
  }

  void _scheduleMidnight() {
    _timer?.cancel();
    final now = ref.read(clockProvider).now().toLocal();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(midnight.difference(now) + slack, () {
      check();
      _scheduleMidnight();
    });
  }
}

/// O dia de hoje para as telas e as contas.
final todayProvider = NotifierProvider<TodayController, LocalDate>(
  TodayController.new,
);
