import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';

import '../corpus/eval_house.dart';

/// Os campos como a primeira versão da demonstração os lia: o primeiro
/// número, a primeira pista de categoria, "ontem"/"dia 5" e, para mexer num
/// lançamento, sempre o último.
Map<String, Object?> baselineSlots(String text, DemoIntent intent) {
  final date = DemoText.date(text, EvalHouse.today);
  return {
    'amount': DemoText.cents(text),
    'category': EvalHouse.catalog.categoryIn(text)?.id,
    'date': date == null ? null : DemoText.iso(date),
    'payment': EvalHouse.catalog.paymentIn(text),
    'target': EvalHouse.entries.first['id'],
  };
}
