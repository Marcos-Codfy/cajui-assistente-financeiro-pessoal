import 'dart:convert';

import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/assistant/write_receipt.dart';

/// O que saiu de um sim: a resposta, o que foi para o histórico e as
/// propostas que não chegaram a ser gravadas por falha do servidor.
typedef Committed = ({
  AssistantAnswer answer,
  List<ChatMessage> written,
  List<Proposal> unsaved,
});

/// Grava as propostas confirmadas, uma a uma, e conta o que aconteceu com
/// cada uma (RN-1204).
abstract final class BatchCommit {
  static const _changed =
      'O cadastro mudou desde que eu perguntei, e nada foi gravado. Peça de '
      'novo.';

  /// Grava [proposals]. [rest] são as que continuam esperando.
  ///
  /// A que já não cabe no livro é pulada, e as outras entram. Se o disco
  /// falhar antes da primeira, a falha sobe; depois dela, o que já entrou é
  /// contado, e o resto volta em `unsaved`.
  static Future<Committed> of(
    List<Proposal> proposals, {
    ProposalBatch? rest,
  }) async {
    final done = <(Proposal, AssistantAction)>[];
    final refused = <Proposal>[];
    for (final (index, proposal) in proposals.indexed) {
      try {
        done.add((proposal, await proposal.commit()));
      } on ToolRefusal {
        refused.add(proposal);
      } on Object {
        if (done.isEmpty) rethrow;
        return _told(done, refused, proposals.sublist(index), rest);
      }
    }
    return _told(done, refused, const [], rest);
  }

  static Committed _told(
    List<(Proposal, AssistantAction)> done,
    List<Proposal> refused,
    List<Proposal> unsaved,
    ProposalBatch? rest,
  ) => (
    answer: AssistantAnswer(
      text: [
        if (done.isEmpty) _changed else _receipt(done),
        if (done.isNotEmpty && refused.isNotEmpty)
          'Não gravei ${_names(refused)}, porque o cadastro mudou.',
        if (unsaved.isNotEmpty)
          'Não consegui gravar ${_names(unsaved)}. Tente de novo.',
        if (unsaved.isEmpty) ?rest?.question,
      ].join(' '),
      actions: [for (final (_, action) in done) action],
      proposals: rest,
    ),
    written: [
      for (final (proposal, action) in done) ..._exchange(proposal, action),
    ],
    unsaved: unsaved,
  );

  /// "Pronto, guardei os 3: Nubank, Neon e Inter." em vez de três frases
  /// iguais, que na voz cansam.
  static String _receipt(List<(Proposal, AssistantAction)> done) {
    final kinds = {for (final (_, action) in done) action.kind};
    if (done.length == 1 ||
        kinds.length > 1 ||
        !kinds.first.endsWith('Saved')) {
      return [for (final (_, action) in done) WriteReceipt.of(action)]
          .join(' ');
    }
    final names = _names([for (final (proposal, _) in done) proposal]);
    return 'Pronto, guardei: $names.';
  }

  static String _names(List<Proposal> proposals) {
    final names = [for (final each in proposals) each.subject];
    if (names.length == 1) return names.single;
    return '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
  }

  /// O pedido e o resultado, como ficam no histórico: é daí que a IA tira o
  /// id quando a pessoa diz "desfaz" logo depois.
  static List<ChatMessage> _exchange(Proposal proposal, AssistantAction done) {
    final call = proposal.request;
    if (call == null) return const [];
    return [
      ChatMessage.assistant('', toolCalls: [call]),
      ChatMessage.tool(
        jsonEncode({'ok': true, 'id': done.id, 'o_que': done.label}),
        toolCallId: call.id,
      ),
    ];
  }
}
