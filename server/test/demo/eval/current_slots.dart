import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/demo_slots.dart';
import 'package:server/src/demo/nlp/entry_matcher.dart';

import '../corpus/eval_house.dart';

/// Os campos como a Juju em vigor os lê: `DemoSlots` e, para mexer num
/// lançamento antigo, o `EntryMatcher` (sem pista, o último lançado).
Map<String, Object?> currentSlots(String text, DemoIntent intent) {
  final slots = DemoSlots.read(
    text,
    intent,
    EvalHouse.catalog,
    EvalHouse.today,
  );
  final matcher = EntryMatcher(EvalHouse.catalog, EvalHouse.today);
  return {
    'amount': slots.amount,
    'category': slots.category?.id,
    'date': slots.isoDate,
    'payment': slots.payment,
    'target':
        matcher.pick(slots.reference, EvalHouse.entries) ??
        EvalHouse.entries.first['id'],
  };
}
