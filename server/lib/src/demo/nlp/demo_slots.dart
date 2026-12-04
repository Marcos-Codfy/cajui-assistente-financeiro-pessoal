import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/nlp/category_matcher.dart';
import 'package:server/src/demo/nlp/date_reader.dart';
import 'package:server/src/demo/nlp/edit_phrase.dart';

/// Os campos de um pedido: valor, categoria, data, forma, parcelas e o
/// trecho que aponta um lançamento antigo.
///
/// Junta numa leitura só o que antes cada resposta tirava por conta própria,
/// para o gasto, a correção e a avaliação lerem a frase do mesmo jeito.
final class DemoSlots {
  new _({
    required this.amount,
    required this.category,
    required this.date,
    required this.payment,
    required this.installments,
    required this.reference,
  });

  /// Lê [text], pedido [intent], com o [catalog] da casa e o dia [today].
  factory read(
    String text,
    DemoIntent intent,
    DemoCatalog catalog,
    LocalDate today,
  ) {
    final (:target, :change) = EditPhrase.split(text, intent, catalog);
    return DemoSlots._(
      amount: AmountExtractor.first(change),
      category: intent == DemoIntent.recategorize
          ? catalog.lastCategoryIn(change)
          : catalog.categoryIn(change),
      date: DateReader.read(change, today),
      payment: catalog.paymentIn(change),
      installments: DemoText.installments(change),
      reference: target,
    );
  }

  /// O valor, em centavos.
  final int? amount;

  /// A categoria e a palavra que a apontou.
  final CategoryMention? category;

  /// A data, quando não é hoje.
  final LocalDate? date;

  /// A forma de pagamento, no vocabulário das ferramentas.
  final String? payment;

  /// Quantas parcelas, quando parcelado.
  final int? installments;

  /// O trecho que aponta o lançamento antigo; vazio quando é o último.
  final String reference;

  /// A data como as ferramentas pedem, AAAA-MM-DD.
  String? get isoDate => date == null ? null : DemoText.iso(date!);
}
