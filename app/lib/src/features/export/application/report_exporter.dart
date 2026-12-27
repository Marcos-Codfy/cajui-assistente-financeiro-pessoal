import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quem transforma o relatório num arquivo e o entrega (RN-1205).
abstract interface class ReportExporter {
  /// Entrega [report] em PDF, com a leitura [reading] da Juju, quando há.
  Future<void> export(MonthReport report, {String? reading});
}

/// O exportador. A raiz do app decide qual.
final reportExporterProvider = Provider<ReportExporter>(
  (ref) => throw StateError('reportExporterProvider sem override na raiz.'),
);
