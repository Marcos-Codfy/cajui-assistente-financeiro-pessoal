import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:server/src/assistant/write_receipt.dart';

/// A resposta que o servidor escreve sozinho: a que apresenta uma proposta e
/// a que acompanha uma peça do app.
///
/// Uma volta a mais à IA, só para redigir o que já se sabe, seria silêncio
/// para quem espera (e uma chance de ela dizer que já guardou).
abstract final class ProposalAnswer {
  static const _oneByOne = 'Vamos uma coisa de cada vez.';

  /// A resposta que diz [says] e abre [batch]. O que já foi gravado na mesma
  /// pergunta, em [actions], é dito antes. Na voz, [gate] já confirmou as
  /// gravações, e só o resto sai ([isVoice]).
  ///
  /// Sem [isRich] — o app de ontem, que mostra uma proposta só —, as outras
  /// ficam para depois, e a pessoa fica sabendo.
  static AssistantAnswer of(
    ProposalBatch? batch,
    List<AssistantAction> actions, {
    required SpokenGate? gate,
    required bool isVoice,
    bool isRich = true,
    List<String> says = const [],
  }) {
    final live = gate != null && !gate.isClosed ? gate : null;
    final alreadyHeard = live != null && isVoice;
    final isCut = batch != null && batch.proposals.length > 1 && !isRich;
    final shown = isCut ? ProposalBatch([batch.first]) : batch;
    final text = [
      if (!alreadyHeard)
        for (final action in actions) WriteReceipt.of(action),
      ...says,
      if (isCut) _oneByOne,
      ?shown?.question,
    ].join(' ');
    live?.tell(text);
    return AssistantAnswer(
      text: live?.told ?? text,
      actions: actions,
      proposals: shown,
    );
  }
}
