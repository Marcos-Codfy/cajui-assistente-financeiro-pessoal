import 'dart:convert';

import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_text.dart';

/// A leitura de extrato da demonstração: responde ao mesmo pedido que o
/// `AiStatementReader` faz ao modelo, com o mesmo JSON, lendo por padrões.
///
/// Cobre o extrato em tabela, uma movimentação por linha ("05/11 PADARIA
/// 18,50"). O print da lista de um app de banco, com a movimentação em
/// várias linhas, fica para a IA de verdade. Tudo o que vem depois — a
/// conferência das linhas, a conversa por blocos e a gravação — é o do
/// servidor e o do app, sem atalho.
abstract final class DemoStatement {
  static final _numbered = RegExp(r'^\[(\d+)\]\s?(.*)$');
  static final _movement = RegExp(
    r'^(\d{1,2})[/.-](\d{1,2})(?:[/.-]\d{2,4})?\s+(.+?)\s+'
    r'([+-])?\s*(?:R\$\s*)?(\d{1,3}(?:\.\d{3})*,\d{2})\s*([CD])?$',
  );
  static final _notMovement = RegExp(r'\b(SALDO|TOTAL|LIMITE)\b');

  /// O JSON da página descrita em [user], o texto que o servidor monta.
  static String answer(String user) {
    final catalog = _catalog(user);
    final lines = [
      for (final raw in user.split('\n'))
        if (_numbered.firstMatch(raw.trim()) case final numbered?)
          ?_line(int.parse(numbered[1]!), numbered[2]!.trim(), catalog),
    ];
    return jsonEncode({'period': null, 'lines': lines});
  }

  static DemoCatalog _catalog(String user) {
    const head = 'categories: ';
    final line = user
        .split('\n')
        .firstWhere((line) => line.startsWith(head), orElse: () => '$head[]');
    final decoded = jsonDecode(line.substring(head.length));
    return DemoCatalog({
      'categorias': [
        for (final category in decoded as List)
          if (category is Map) {'id': category['id'], 'nome': category['name']},
      ],
    });
  }

  static Map<String, Object?>? _line(
    int number,
    String text,
    DemoCatalog catalog,
  ) {
    final match = _movement.firstMatch(text);
    if (match == null || _notMovement.hasMatch(text.toUpperCase())) {
      return null;
    }
    final description = _readable(match[3]!);
    final kind = _kind(match[3]!.toUpperCase(), match[4], match[6]);
    final category = kind == 'expense' ? catalog.categoryIn(description) : null;
    return {
      'line': number,
      'day': int.parse(match[1]!),
      'month': int.parse(match[2]!),
      'year': null,
      'description': description,
      'amountCents': DemoText.cents(match[5]!),
      'kind': kind,
      'categoryId': category?.id,
      'confidence': category == null ? 'low' : 'high',
      'paymentKind': _payment(match[3]!.toUpperCase(), kind),
    };
  }

  /// "IFD*IFOOD" vira "Ifood"; "UBER *TRIP" vira "Uber Trip".
  static String _readable(String raw) {
    final words = raw
        .replaceAll(RegExp(r'^[A-Z]{2,4}\*'), '')
        .replaceAll('*', ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word[0] + word.substring(1).toLowerCase());
    final text = words.join(' ');
    return text.length > 60 ? text.substring(0, 60) : text;
  }

  static String _kind(String upper, String? sign, String? credit) {
    if (RegExp('FATURA').hasMatch(upper)) return 'cardPayment';
    if (RegExp(r'\b(SAQUE|APLICACAO|RESGATE)\b').hasMatch(upper)) {
      return 'ownTransfer';
    }
    final income =
        sign == '+' ||
        credit == 'C' ||
        RegExp('RECEB|DEPOSITO|ESTORNO|SALARIO|RENDIMENTO').hasMatch(upper);
    return income ? 'income' : 'expense';
  }

  static String? _payment(String upper, String kind) {
    if (kind != 'expense') return null;
    return upper.contains('PIX') ? 'pix' : 'debit';
  }
}
