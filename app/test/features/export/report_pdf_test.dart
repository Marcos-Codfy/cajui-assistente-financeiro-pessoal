import 'dart:convert';

import 'package:cajui/src/features/export/infrastructure/pdf_font.dart';
import 'package:cajui/src/features/export/infrastructure/pdf_writer.dart';
import 'package:cajui/src/features/export/infrastructure/report_pdf.dart';
import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

const PdfInk _ink = (red: 0, green: 0, blue: 0);

String _hex(String text) =>
    [for (final unit in text.codeUnits) unit.toRadixString(16)].join();

MonthReport _report({int entries = 0}) => MonthReport.of(
  Finances(
    categories: {for (final each in DefaultCatalog.categories) each.id: each},
    plans: const [],
    entries: [
      for (var i = 0; i < entries; i++)
        Entry.create(
          id: 'e$i',
          description: 'Compra $i',
          amount: Money.fromCents(1000 + i),
          occurredOn: LocalDate(2026, 9, 1 + i % 20),
          category: DefaultCatalog.categories[i % 12],
          paymentLines: [
            PaymentLine(
              paymentMethodId: 'pix',
              kind: PaymentMethodKind.pix,
              amount: Money.fromCents(1000 + i),
            ),
          ],
          today: LocalDate(2026, 9, 20),
        ).valueOrNull!,
    ],
  ),
  const BudgetMonth(2026, 9),
  today: LocalDate(2026, 9, 20),
);

void main() {
  test('RN-1205 · o índice do PDF aponta para onde cada objeto começa', () {
    final file = ascii.decode(ReportPdf.of(_report(entries: 40)));
    final offsets = RegExp(
      r'^(\d{10}) 00000 n ',
      multiLine: true,
    ).allMatches(file);
    expect(offsets, isNotEmpty);
    for (final (index, match) in offsets.indexed) {
      final at = int.parse(match.group(1)!);
      expect(file.substring(at), startsWith('${index + 1} 0 obj'));
    }
    final start = RegExp(r'startxref\n(\d+)').firstMatch(file)!.group(1)!;
    expect(file.substring(int.parse(start)), startsWith('xref'));
  });

  test('RN-1205 · mês cheio vira a página, e mês vazio ainda sai', () {
    String count(MonthReport report) =>
        RegExp(r'/Count (\d+)')
            .firstMatch(ascii.decode(ReportPdf.of(report)))!
            .group(1)!;
    expect(int.parse(count(_report(entries: 40))), greaterThan(1));
    expect(count(_report()), '1');
  });

  test('a leitura da Juju vai junto; emoji some e acento fica', () {
    final file = ascii.decode(
      ReportPdf.of(_report(), reading: 'Você gastou bem 🎉'),
    );
    expect(file, contains(_hex('Você gastou bem')));
    expect(file, isNot(contains('d83c')));
  });

  test('parêntese e barra no texto não quebram o arquivo', () {
    final writer = PdfWriter()
      ..addPage()
      ..text(r'Loja (2) \ filial', 10, 10, 10, _ink);
    expect(ascii.decode(writer.build()), contains(_hex(r'Loja (2) \ filial')));
  });

  test('nenhuma linha passa da largura, nem com palavra enorme', () {
    final text = 'Pagamento ${'x' * 200} no mercado da esquina ' * 3;
    final lines = PdfFont.wrap(text, 10, 200);
    for (final line in lines) {
      expect(PdfFont.widthOf(line, 10), lessThanOrEqualTo(200));
    }
    expect(lines.join().replaceAll(' ', ''), text.replaceAll(' ', ''));
  });
}
