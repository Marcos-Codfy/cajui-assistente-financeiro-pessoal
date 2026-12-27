import 'package:server/src/assistant/registry/registry_item.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/registry/item_name.dart';
import 'package:server/src/demo/registry/registry_fields.dart';

/// Os argumentos das ferramentas de cadastro, tirados de uma frase.
///
/// O mesmo leitor serve para cadastrar, corrigir e mudar uma proposta
/// aberta, para os três entenderem a frase do mesmo jeito.
abstract final class RegistryRequest {
  static final _cardAnchor = RegExp(r'\bcartao\b');
  static final _purchaseAnchor = RegExp(
    r'\b(?:comprei|parcelei|compra d[aeo]|parcelas? d[aeo]'
    r'|parcelamento d[aeo])\b',
  );
  static final _creditorAnchor = RegExp(
    r'\b(?:divida|emprestimo|financiamento|devo|devendo)\b.*?'
    r'\b(?:com|do|da|no|na|para|pra|pro|ao)\s+(?!(?:valor|dia|mes|total)\b)',
  );
  static final _billAnchor = RegExp(
    r'\b(?:conta fixa|assinatura|assinei|mensalidade)\b',
  );
  static final _verb = RegExp(
    r'\b(?:cadastr|adicion|inclu|cri|registr|coloc|bot|poe|guard|anot)\w*\b',
  );
  static final _rename = RegExp(
    r'\bnome\b(?:.*\b(?:para|pra)\b|\s+e\b)|\bchama(?:r|do)?\b'
    r'|\brenome\w*\b.*\b(?:para|pra)\b',
  );
  static final _color = RegExp(
    r'\bcor\b.*\b(?:para|pra|e|de)\s+([a-z]+)|\bdeixa\b.*\s([a-z]+)$',
  );

  /// Os argumentos para cadastrar um [item] dito em [text]. O que a pessoa
  /// não disse fica de fora.
  static Map<String, Object?> register(
    RegistryItem item,
    String text,
    DemoCatalog catalog,
  ) {
    final name = nameOf(item, text);
    final said = {
      ..._fields(item, text, hasInstallments: false),
      _nameKey(item): ?name,
    };
    return switch (item) {
      RegistryItem.installment => {
        'cartao_id':
            ?catalog.itemIn(RegistryItem.card, text) ??
            catalog.onlyItem(RegistryItem.card),
        ...said,
      },
      RegistryItem.debt => {'tipo': ?_debtKind(text), ...said},
      RegistryItem.fixedBill => {
        'categoria_id': ?_categoryOf(text, catalog),
        'forma': ?catalog.paymentIn(text),
        if (DemoText.plain(text).contains('assina')) 'grupo': 'assinatura',
        ...said,
      },
      RegistryItem.card => said,
    };
  }

  static final _cards = RegExp(r'\bcartoes\b\s*:?\s*');
  static final _between = RegExp(r'\s*,\s*|\s+e\s+(?!vence|fecha)');

  /// Vários cartões numa frase só: "cadastra os cartões Arara e Jabuti".
  /// Nulo quando não são dois ou mais.
  static List<Map<String, Object?>>? cards(String text) {
    final match = _cards.firstMatch(DemoText.plain(text));
    if (match == null) return null;
    final found = <Map<String, Object?>>[];
    for (final part in text.substring(match.end).split(_between)) {
      final name = ItemName.after(RegExp('^'), part);
      final fields = _fields(RegistryItem.card, part, hasInstallments: false);
      if (name != null) {
        found.add({...fields, 'nome': name});
      } else if (found.isNotEmpty) {
        // ", vence 10" continua falando do cartão de antes.
        found.last.addAll(fields);
      }
    }
    return found.length > 1 ? found : null;
  }

  /// O que [text] muda num [item] já cadastrado, ou numa proposta com os
  /// argumentos [current].
  static Map<String, Object?> changes(
    RegistryItem item,
    String text, {
    Map<String, Object?> current = const {},
  }) => {
    ..._fields(
      item,
      text,
      hasInstallments: current.isEmpty || current.containsKey('total_parcelas'),
    ),
    _nameKey(item): ?ItemName.after(_rename, text),
  };

  static final _restore = RegExp(
    r'\b(?:devolv|recuper|restaur|traz|traga|volta|desfa)\w*\b'
    r'(?:.*\b(?:cartao|parcela|divida|emprestimo|financiamento|assinatura'
    r'|conta fixa|conta)\b)?',
  );

  /// O nome do item que [text] pede de volta.
  static String? targetName(String text) => ItemName.after(_restore, text);

  /// O nome do [item] que [text] cadastra.
  static String? nameOf(RegistryItem item, String text) => switch (item) {
    RegistryItem.card => ItemName.after(_cardAnchor, text),
    RegistryItem.installment => ItemName.after(_purchaseAnchor, text),
    RegistryItem.debt => ItemName.after(_creditorAnchor, text),
    RegistryItem.fixedBill =>
      ItemName.after(_billAnchor, text) ?? ItemName.after(_verb, text),
  };

  static String _nameKey(RegistryItem item) => switch (item) {
    RegistryItem.installment => 'descricao',
    RegistryItem.debt => 'credor',
    RegistryItem.card || RegistryItem.fixedBill => 'nome',
  };

  static Map<String, Object?> _fields(
    RegistryItem item,
    String text, {
    required bool hasInstallments,
  }) {
    final read = RegistryFields.read(text);
    final color = _color.firstMatch(DemoText.plain(text));
    return switch (item) {
      RegistryItem.card => {
        'dia_fechamento': ?read.closingDay,
        'dia_vencimento': ?read.dueDay,
        'limite_centavos': ?read.limit ?? read.amount,
        'cor': ?color?[1] ?? color?[2],
      },
      RegistryItem.installment => {
        'valor_parcela_centavos': ?read.amount,
        ..._parts(read),
      },
      RegistryItem.debt => _debtFields(
        read,
        isParted: hasInstallments || read.total != null,
      ),
      RegistryItem.fixedBill => {
        'valor_centavos': ?read.amount,
        'dia_vencimento': ?read.dueDay,
      },
    };
  }

  static Map<String, Object?> _debtFields(
    RegistryFields read, {
    required bool isParted,
  }) => {
    (isParted ? 'valor_parcela_centavos' : 'saldo_centavos'): ?read.amount,
    ..._parts(read, asPaid: true),
    'dia_vencimento': ?read.dueDay,
    'valor_para_quitar_centavos': ?read.payoff,
  };

  static String? _categoryOf(String text, DemoCatalog catalog) {
    final id = catalog.categoryIn(text)?.id ?? catalog.fallbackCategory;
    return id.isEmpty ? null : id;
  }

  /// A dívida só conhece as pagas: "estou na 5" são quatro pagas.
  static Map<String, Object?> _parts(
    RegistryFields read, {
    bool asPaid = false,
  }) {
    final next = read.next;
    final paid = read.paid ?? (asPaid && next != null ? next - 1 : null);
    return {
      'total_parcelas': ?read.total,
      'parcelas_pagas': ?paid,
      if (paid == null) 'proxima_parcela': ?next,
    };
  }

  static String? _debtKind(String text) {
    final words = DemoText.plain(text);
    if (words.contains('financ')) return 'financiamento';
    if (words.contains('emprest')) return 'emprestimo';
    if (words.contains('atrasad')) return 'conta_atrasada';
    return RegExp(r'\b(?:amig|tio|tia|irma|primo|prima|mae|pai)')
            .hasMatch(words)
        ? 'pessoa'
        : null;
  }
}
