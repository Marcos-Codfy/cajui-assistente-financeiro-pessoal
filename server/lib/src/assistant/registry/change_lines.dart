import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// As linhas de uma correção: só o que muda, com o antes e o depois.
abstract final class ChangeLines {
  /// Compara [before] e [after], campo a campo. Correção que não muda nada
  /// é recusada: a pessoa confirmaria uma gravação vazia.
  static List<ProposalLine> between(
    Map<String, String> before,
    Map<String, String> after,
  ) {
    final lines = [
      for (final MapEntry(key: label, value: now) in after.entries)
        if (before[label] != now)
          (label: label, value: '${before[label] ?? 'vazio'} → $now'),
    ];
    if (lines.isEmpty) {
      throw const ToolRefusal(
        'a correção não muda nada: o cadastro já está assim',
      );
    }
    return lines;
  }

  /// As mudanças por extenso, para a pergunta: "limite de R$ 1.000,00 para
  /// R$ 2.000,00".
  static String spoken(List<ProposalLine> lines) => lines
      .map((line) {
        final [before, now] = line.value.split(' → ');
        return '${line.label.toLowerCase()} de $before para $now';
      })
      .join(', ');

  /// Os campos de um cadastro novo, como linhas.
  static List<ProposalLine> all(Map<String, String> fields) => [
    for (final MapEntry(key: label, :value) in fields.entries)
      (label: label, value: value),
  ];
}
