import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/demo_text.dart';

/// As regras que reconhecem um pedido de cadastro e de que item ele fala:
/// cartão, parcela, dívida ou conta fixa.
///
/// São um dos votos do classificador, como as regras de gasto. Pedem sempre
/// duas pistas juntas, a ação e o item, porque "paguei no cartão" fala de
/// cartão e não é cadastro.
abstract final class RegistryPhrase {
  static const _noun =
      'cartao|cartoes|parcela|parcelamento|divida|emprestimo|financiamento'
      '|conta fixa|assinatura|mensalidade';
  static const _article =
      '(?:(?:o|a|os|as|um|uma|meu|minha|esse|essa|d[oa]) )*';

  static final _register = RegExp(
    r'\b(?:cadastr|adicion|inclu|cri|registr|coloc|bot|poe|guard|anot)\w* '
    '(?:ai )?$_article(?:novo |nova )?(?:$_noun)'
    r'\b'
    r'|\bcadastr\w*\b(?!.*\b(?:gasto|lancamento|compra de hoje)\b)'
    r'|\b(?:tenho|peguei|fiz|abri|assinei) (?:um|uma)(?: novo| nova)? '
    '(?:$_noun)\\b'
    r'|\b(?:devo|devendo) \d',
  );

  /// Compra que já vinha sendo paga: o total e o quanto já foi.
  static final _running = RegExp(
    r'\b(?:comprei|parcelei|compra)\b.*\b(?:ja paguei|ja foram|pagas'
    r'|(?:estou|to|vou) na)\b',
  );
  static final _remove = RegExp(
    r'\b(?:apag|exclu|remov|tir|delet|cancel|encerr)\w* '
    '$_article(?:$_noun)\\b'
    r'|\bencerr\w* ',
  );
  static final _removeNamed = RegExp(
    r'\b(?:apag|exclu|remov|delet)\w* (?:o|a|meu|minha) (.+)$',
  );
  static final _restore = RegExp(
    r'\b(?:devolv|recuper|restaur)\w* '
    '|\\b(?:traz|traga|volta)\\b.*\\b(?:de volta|$_noun)\\b'
    '|\\bdesfa\\w* .*\\b(?:$_noun|cadastro|exclusao)\\b',
  );
  static final _change = RegExp(
    r'\b(?:mud|corrig|alter|troc|atualiz|ajust|renome|sub|aument|baix'
    r'|diminu|pass|reajust)\w*\b|\bagora\b|\bquit\w* (?:\w+ ){0,2}por\b'
    r'|\b(?:limite|fechamento|vencimento|cor|nome) d[oa]\b'
    r'|\b(?:fecha|vence)\b',
  );
  static final _asks = RegExp(
    r'\?|^(?:quanto|qual|quais|quando|que dia|o que|onde|como|cade)\b',
  );
  static final _fieldWord = RegExp(
    r'\b(?:limite|fechamento|vencimento|fecha|vence|cor|nome|valor|parcela'
    r'|mensalidade)\b',
  );

  /// O pedido de cadastro que [text] faz, ou `null` quando não é um.
  static DemoIntent? intentOf(String text, DemoCatalog catalog) {
    final words = DemoText.plain(text).trim();
    if (_asks.hasMatch(words)) return null;
    if (_restore.hasMatch(words)) return DemoIntent.restoreItem;
    if (_remove.hasMatch(words)) return DemoIntent.removeItem;
    final named = _removeNamed.firstMatch(words)?[1];
    if (named != null && _isRegistered(named, catalog)) {
      return DemoIntent.removeItem;
    }
    if (_register.hasMatch(words) || _running.hasMatch(words)) {
      return DemoIntent.registerItem;
    }
    return _corrects(words, catalog) ? DemoIntent.correctItem : null;
  }

  static bool _isRegistered(String named, DemoCatalog catalog) =>
      RegExp(r'^\S+$').hasMatch(named) &&
      (catalog.itemIn(RegistryItem.card, named) != null ||
          catalog.itemIn(RegistryItem.debt, named) != null);

  /// Corrigir pede três pistas: a mudança, um valor novo e o item. Sem as
  /// três, "o uber agora é 20" corrigiria uma conta fixa.
  static bool _corrects(String words, DemoCatalog catalog) {
    final hasNew = RegExp(r'\d|\b(?:para|pra|mil|cem|\w+entos)\b|chama')
        .hasMatch(words);
    if (!_change.hasMatch(words) || !hasNew) return false;
    final item = RegExp('\\b(?:$_noun)\\b').hasMatch(words);
    final named = RegistryItem.values.any(
      (kind) => catalog.itemIn(kind, words) != null,
    );
    return item && _fieldWord.hasMatch(words) || named;
  }

  static final _debt = RegExp(
    r'\b(?:divida|emprestimo|financiamento|devo|devendo|credor|quit\w*)\b',
  );
  static final _bill = RegExp(
    r'\b(?:conta fixa|assinatura|assinei|mensalidade|academia)\b',
  );
  static final _installment = RegExp(
    r'\b(?:comprei|compra|parcelei|parcela|parcelas|parcelamento|vezes|\d+x)\b',
  );

  /// De que item a frase fala, pelas palavras dela; `null` sem pista.
  static RegistryItem? itemOf(String text) {
    final words = DemoText.plain(text);
    if (_debt.hasMatch(words)) return RegistryItem.debt;
    if (_bill.hasMatch(words)) return RegistryItem.fixedBill;
    if (_installment.hasMatch(words)) return RegistryItem.installment;
    if (RegExp(r'\bcart(?:ao|oes)\b').hasMatch(words)) return RegistryItem.card;
    return RegExp(r'\b(?:todo dia|todo mes|por mes|conta)\b').hasMatch(words)
        ? RegistryItem.fixedBill
        : null;
  }
}
