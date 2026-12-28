import 'package:server/src/assistant/amount_check.dart';

import 'exam_case.dart';

/// O que aconteceu numa conversa da prova.
typedef ExamRun = ({
  ExamCase asked,
  String answer,
  Set<String> tools,
  Map<String, int> written,
  List<String> pieces,
  int missing,
  List<String> models,
  bool isSmart,
  bool isFallback,
  Duration took,
});

/// A correção de uma resposta.
abstract final class ExamGrade {
  /// Os erros de [run]; vazio quando está certa.
  static List<String> of(ExamRun run) {
    final asked = run.asked;
    final said = AmountCheck.writtenIn(run.answer).toSet();
    return [
      if (run.isFallback) 'resposta de formato fixo',
      if (run.answer.isEmpty) 'sem resposta',
      if (asked.tools.isNotEmpty && asked.tools.intersection(run.tools).isEmpty)
        'usou ${run.tools}, e não ${asked.tools}',
      for (final cents in asked.says)
        if (!said.contains(cents)) 'não disse ${cents / 100}',
      if (asked.anyOf.isNotEmpty && !asked.anyOf.any(run.answer.contains))
        'faltou um de ${asked.anyOf}',
      for (final text in asked.never)
        if (run.answer.contains(text)) 'disse "$text"',
      for (final piece in asked.pieces)
        if (!run.pieces.contains(piece)) 'não desenhou $piece',
      if (run.missing != asked.missing)
        'deixou ${run.missing} dados em aberto, e não ${asked.missing}',
      if (run.isSmart &&
          asked.engine != null &&
          asked.engine != run.models.lastOrNull)
        'terminou no ${run.models.lastOrNull}, e não no ${asked.engine}',
      ..._writes(asked.writes, run.written),
    ];
  }

  static Iterable<String> _writes(
    Map<String, int> expected,
    Map<String, int> written,
  ) sync* {
    for (final type in {...expected.keys, ...written.keys}) {
      final (want, got) = (expected[type] ?? 0, written[type] ?? 0);
      if (want != got) yield 'gravou $got de $type, e não $want';
    }
  }
}
