import 'dart:typed_data';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/coach/application/report_words.dart';
import 'package:cajui/src/features/export/infrastructure/pdf_sheet.dart';
import 'package:domain/domain.dart';

/// O relatório de um mês no papel (RN-1205), com os mesmos números e as
/// mesmas frases da tela.
abstract final class ReportPdf {
  static const _largest = 10;

  /// O arquivo de [report], com a leitura [reading] da Juju, quando há.
  static Uint8List of(MonthReport report, {String? reading}) {
    final sheet = PdfSheet()
      ..cover(ReportWords.title(report), ReportWords.headline(report));
    _summary(sheet, report);
    if (reading != null) {
      sheet
        ..heading('A leitura da Juju')
        ..paragraph(reading);
    }
    _categories(sheet, report.period.categories);
    _weeks(sheet, report.weeks);
    _attention(sheet, report);
    _entries(sheet, report.period.entries);
    final days = report.period.range;
    return sheet.close(
      'Cajui · ${DateLabels.long(days.start)} a ${DateLabels.long(days.end)}',
    );
  }

  static void _summary(PdfSheet sheet, MonthReport report) {
    final period = report.period;
    sheet
      ..row('Entrou na conta', _brl(period.cameIn))
      ..row('Saiu da conta', _brl(period.wentOut))
      ..row('Gastos, com o cartão', _brl(period.spent.cash));
    if (period.spent.mealVoucher.isPositive) {
      sheet.row('No vale', _brl(period.spent.mealVoucher));
    }
    sheet.paragraph(ReportWords.versus(report), isSoft: true);
  }

  static void _categories(PdfSheet sheet, List<CategoryChange> changes) {
    if (changes.isEmpty) return;
    final hasBefore = changes.any((change) => change.before.isPositive);
    sheet.heading('Para onde foi');
    if (hasBefore) {
      sheet.paragraph('O risco marca o período anterior.', isSoft: true);
    }
    final most = ReportWords.largestOf(changes);
    for (final change in changes) {
      sheet.bar(
        change.name,
        _brl(change.amount),
        share: change.amount.cents / most,
        mark: change.before.cents / most,
        note: hasBefore ? ReportWords.change(change) : null,
      );
    }
  }

  static void _weeks(PdfSheet sheet, List<WeekSpending> weeks) {
    final most = weeks.fold(
      0,
      (most, week) => week.spent.cents > most ? week.spent.cents : most,
    );
    if (most == 0) return;
    sheet.heading('Semana a semana');
    for (final week in weeks) {
      sheet.bar(
        ReportWords.daysOf(week),
        _brl(week.spent),
        share: week.spent.cents / most,
      );
    }
  }

  static void _attention(PdfSheet sheet, MonthReport report) {
    final notes = ReportWords.highlights(report);
    if (notes.isNotEmpty) sheet.heading('O que chamou atenção');
    notes.forEach(sheet.paragraph);
    if (ReportWords.advice(report) case final advice?) {
      sheet
        ..heading('O que fazer agora')
        ..paragraph(advice);
    }
  }

  static void _entries(PdfSheet sheet, List<Entry> entries) {
    if (entries.isEmpty) return;
    sheet.heading('Os maiores gastos');
    for (final entry in entries.take(_largest)) {
      sheet.row(
        '${DateLabels.short(entry.occurredOn)}  ${entry.description}',
        _brl(entry.amount),
      );
    }
  }

  static String _brl(Money amount) => MoneyFormat.brl(amount);
}
