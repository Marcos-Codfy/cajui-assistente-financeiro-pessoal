import 'package:cajui/src/features/export/infrastructure/month_workbook.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

const BudgetMonth _october = BudgetMonth(2026, 10);

PaymentLine _line(String id, PaymentMethodKind kind, int cents) => PaymentLine(
  paymentMethodId: id,
  kind: kind,
  amount: Money.fromCents(cents),
);

Entry _entry(String id, int day, List<PaymentLine> lines) => Entry.create(
  id: id,
  description: 'Compra $id',
  amount: lines.fold(Money.zero, (sum, line) => sum + line.amount),
  occurredOn: LocalDate(2026, 10, day),
  category: DefaultCatalog.emptyBook.categoryOf('groceries'),
  paymentLines: lines,
  today: LocalDate(2026, 12, 31),
).valueOrNull!;

MonthExport _export(List<Entry> entries) {
  final categories = DefaultCatalog.emptyBook.categoriesById;
  final finances = Finances(
    categories: categories,
    plans: const [],
    entries: entries,
  );
  return MonthExport.of(
    month: _october,
    budget: finances.budgetFor(_october),
    record: finances.recordOf(_october),
    toPay: Money.zero,
    entries: entries,
    reversals: const [],
    categories: categories,
    methodName: (id) => id,
  );
}

XlsxSheet _summaryOf(MonthExport export) =>
    MonthWorkbook.of(export).firstWhere((sheet) => sheet.name == 'Resumo');

List<String> _texts(XlsxSheet sheet) => [
  for (final row in sheet.rows)
    if (row.first case XlsxText(:final text)) text,
];

void main() {
  test('RN-1161 · na aba Conta, o que falta pagar vem depois do saldo', () {
    final entries = [
      _entry('padaria', 5, [_line('pix', PaymentMethodKind.pix, 5000)]),
    ];
    final finances = Finances(
      categories: DefaultCatalog.emptyBook.categoriesById,
      plans: const [],
      entries: entries,
    );
    final account = MonthWorkbook.of(
      MonthExport.of(
        month: _october,
        budget: finances.budgetFor(_october),
        record: finances.recordOf(_october),
        toPay: const Money.fromCents(9000),
        entries: entries,
        reversals: const [],
        categories: finances.categories,
        methodName: (id) => id,
        flow: MonthFlow.of(finances, _october),
        open: const [
          Obligation(
            kind: ObligationKind.bill,
            id: 'luz',
            name: 'Energia',
            amount: Money.fromCents(9000),
            month: _october,
          ),
        ],
      ),
    ).first;
    final texts = _texts(account);

    expect(account.name, 'Conta');
    expect(texts.indexOf('Compra padaria'), greaterThan(0));
    expect(
      texts.indexOf('Energia'),
      greaterThan(texts.indexOf('Saldo do mês')),
    );
  });

  test('RN-1090 · o arquivo leva o nome do mês, e as abas vão da '
      'conta aos lançamentos, com os totais no fim', () {
    final sheets = MonthWorkbook.of(
      _export([
        _entry('mercado', 3, [
          _line('vale', PaymentMethodKind.mealVoucher, 3000),
          _line('pix', PaymentMethodKind.pix, 5600),
        ]),
        _entry('padaria', 5, [_line('pix', PaymentMethodKind.pix, 5000)]),
      ]),
    );
    final entries = sheets.last.rows;
    final total = entries.last;

    expect(MonthWorkbook.fileName(_october), 'cajui-outubro-2026.xlsx');
    expect(
      [for (final sheet in sheets) sheet.name],
      ['Conta', 'Para onde foi', 'Resumo', 'Lançamentos'],
    );
    expect((entries.first.first as XlsxText).text, 'Data');
    expect(entries, hasLength(4), reason: 'título, duas linhas e o total');
    // 56 + 50 em dinheiro; os 30 do vale à parte (RN-111).
    expect((total[5] as XlsxMoney).amount, const Money.fromCents(10600));
    expect((total[6] as XlsxMoney).amount, const Money.fromCents(3000));
  });

  test('o resumo abre com o nome do mês e traz os números do Meu mês', () {
    final summary = _summaryOf(_export(const [])).rows;

    expect((summary.first.single as XlsxText).text, 'Outubro de 2026');
    expect([
      for (final row in summary.skip(2))
        if (row.first case XlsxText(:final text)) text,
    ], contains('Saiu da conta'));
  });

  test('RN-1138 · conta em aberto aparece em "ainda falta pagar" e fica fora '
      'do que saiu', () {
    const finances = Finances(categories: {}, plans: []);
    final export = MonthExport.of(
      month: _october,
      budget: finances.budgetFor(_october),
      record: finances.recordOf(_october),
      toPay: const Money.fromCents(120000),
      entries: const [],
      reversals: const [],
      categories: const {},
      methodName: (id) => id,
    );

    Money valueOf(String label) => _summaryOf(export).rows
        .firstWhere(
          (row) => switch (row.first) {
            XlsxText(:final text) => text == label,
            _ => false,
          },
        )
        .whereType<XlsxMoney>()
        .first
        .amount;

    expect(valueOf('Ainda falta pagar'), const Money.fromCents(120000));
    expect(valueOf('Saiu da conta'), Money.zero);
  });

  test('o Resumo explica o mês: seções na ordem, com barra de proporção '
      'no ranking e na semana a semana', () {
    final sheet = _summaryOf(
      _export([
        _entry('mercado', 3, [_line('pix', PaymentMethodKind.pix, 5600)]),
        _entry('padaria', 12, [_line('pix', PaymentMethodKind.pix, 5000)]),
      ]),
    );
    final sections = [
      for (final row in sheet.rows)
        if (row.first case XlsxText(:final text, style: XlsxStyle.section))
          text,
    ];

    expect(sections, [
      'O mês em números',
      'Para onde foi o dinheiro',
      'Contas fixas e assinaturas',
      'Onde mais gastou',
      'Como pagou',
      'Semana a semana',
      'A conta do mês',
    ]);
    expect(sheet.gridLines, isFalse);
    expect(sheet.dataBars, hasLength(3), reason: 'ranking, lugares, semanas');
    expect(sheet.merges.first, 'A1:D1', reason: 'o título ocupa a largura');
  });

  test('os Lançamentos têm filtro em todas as colunas e linhas listradas', () {
    final sheet = MonthWorkbook.of(
      _export([
        _entry('a', 3, [_line('pix', PaymentMethodKind.pix, 100)]),
        _entry('b', 4, [_line('pix', PaymentMethodKind.pix, 200)]),
      ]),
    ).last;

    expect(sheet.autoFilter, 'A1:H3');
    expect(sheet.rows[1][1].style, XlsxStyle.text);
    expect(sheet.rows[2][1].style, XlsxStyle.zebraText);
  });
}
