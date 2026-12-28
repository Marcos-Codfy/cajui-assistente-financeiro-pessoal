import 'package:domain/domain.dart';

import 'exam_house.dart';

/// O relógio da prova, parado no dia da casa inventada.
final class ExamClock implements Clock {
  /// Cria o relógio.
  const new();

  @override
  DateTime now() => DateTime.utc(2026, 12, 20, 15);

  @override
  LocalDate today() => ExamHouse.today;
}
