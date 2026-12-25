import 'package:cajui/src/features/export/application/report_exporter.dart';
import 'package:cajui/src/features/export/infrastructure/file_hand_off.dart';
import 'package:cajui/src/features/export/infrastructure/pdf_writer.dart';
import 'package:cajui/src/features/export/infrastructure/report_pdf.dart';
import 'package:domain/domain.dart';

/// O relatório em PDF, entregue por [_handOff] (RN-1205).
final class PdfReportExporter implements ReportExporter {
  /// Cria o exportador.
  const new(this._handOff);

  final FileHandOff _handOff;

  @override
  Future<void> export(MonthReport report, {String? reading}) =>
      _handOff.handOff(
        name: 'cajui-relatorio-${report.month}.pdf',
        mimeType: PdfWriter.mimeType,
        bytes: ReportPdf.of(report, reading: reading),
      );
}
