import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/assistant/debt_paydown.dart';
import 'package:server/src/assistant/money_fact_writer.dart';

/// O que a casa já respondeu sobre cada lugar (RN-1174).
///
/// A categoria de "padaria da esquina" foi decidida uma vez pela pessoa; a IA
/// não deve decidir de novo, e às vezes diferente. Vale, nesta ordem: a
/// resposta lembrada (RN-1116), e a categoria do lançamento mais recente do
/// mesmo lugar.
final class CategoryMemory {
  /// Cria a memória sobre [writer].
  const new(this.writer);

  /// Quem grava e quem lê o livro.
  final MoneyFactWriter writer;

  /// Abaixo disto o nome é curto demais para dizer que é o mesmo lugar.
  static const _minKey = 3;

  /// A categoria que a casa dá a [description], ou `null` sem lembrança. Com
  /// [voucher], só vale categoria que o vale paga.
  String? categoryFor(String description, {bool voucher = false}) {
    final key = _keyOf(description);
    if (key == null) return null;
    final known = [_answers.forKey(key)?.categoryId, _lastOf(key)];
    for (final id in known.nonNulls) {
      final category = writer.state.categories[id];
      if (category == null || (voucher && !category.voucherEligible)) continue;
      return id;
    }
    return null;
  }

  /// Lembra que [description] é [categoryId], como o app faz quando a pessoa
  /// corrige na tela.
  Future<void> learn(String description, String categoryId) async {
    final key = _keyOf(description);
    if (key == null || !LearnedAnswerCodec.fits(key)) return;
    final known = _answers.forKey(key);
    if (known?.categoryId == categoryId) return;
    final answer = LearnedAnswer(
      key: key,
      categoryId: categoryId,
      definedAt: writer.stampAfter(known?.definedAt),
      // Nome de pessoa nunca vira exemplo para a IA (RN-1107).
      aboutPerson: LearnedRules.looksLikePerson(key),
    ).merging(known);
    await writer.append(
      writer.newId('answer'),
      DeviceFact.merchantLearned,
      LearnedAnswerCodec.encode(answer),
    );
  }

  LearnedAnswers get _answers => LearnedAnswers.of([
    for (final fact in writer.state.facts)
      if (fact.type == DeviceFact.merchantLearned)
        LearnedAnswerCodec.decode(fact.payload),
  ]);

  String? _lastOf(String key) {
    Entry? last;
    for (final entry in writer.state.entries) {
      if (entry.categoryId == DebtPaydown.categoryId) continue;
      if (_keyOf(entry.description) != key) continue;
      if (last == null || !entry.occurredOn.isBefore(last.occurredOn)) {
        last = entry;
      }
    }
    return last?.categoryId;
  }

  /// A chave do lugar, a mesma do extrato e das telas. Descrição com nome
  /// mascarado ("`[NOME]`") não identifica lugar nenhum.
  static String? _keyOf(String description) {
    if (description.contains('[')) return null;
    final key = MerchantBrand.keyOf(description);
    return key.length < _minKey ? null : key;
  }
}
