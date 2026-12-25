import 'dart:async';

import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os avisos com que a Juju abre a conversa (RN-1208): os do domínio, menos
/// os que a pessoa já dispensou.
class HeadsUpController extends Notifier<List<HeadsUp>> {
  /// Quantos dispensados se guardam: os antigos têm outra data e não voltam
  /// de qualquer jeito.
  static const _remembered = 20;

  @override
  List<HeadsUp> build() {
    final finances = ref.watch(financesProvider);
    final book = ref.watch(ledgerProvider).value;
    if (finances == null || book == null) return const [];
    final dismissed = ref.read(preferencesStoreProvider).read();
    return [
      for (final each in HeadsUp.of(
        finances,
        cards: book.activeCards,
        today: ref.watch(todayProvider),
      ))
        if (!dismissed.dismissedHeadsUps.contains(each.key)) each,
    ];
  }

  /// Dispensa [headsUp]: some na hora, e não volta.
  void dismiss(HeadsUp headsUp) {
    state = [
      for (final each in state)
        if (each.key != headsUp.key) each,
    ];
    unawaited(
      ref.read(preferencesStoreProvider).update((current) {
        final keys = [headsUp.key, ...current.dismissedHeadsUps];
        return current.copyWith(
          dismissedHeadsUps: keys.take(_remembered).toList(),
        );
      }),
    );
  }
}

/// Os avisos de agora.
final NotifierProvider<HeadsUpController, List<HeadsUp>> headsUpProvider =
    NotifierProvider.autoDispose(HeadsUpController.new);
