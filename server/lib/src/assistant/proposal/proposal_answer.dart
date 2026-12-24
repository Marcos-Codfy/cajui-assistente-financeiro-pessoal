import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:server/src/assistant/write_receipt.dart';

/// Monta a resposta que apresenta uma proposta.
///
/// Quem escreve é o servidor, e não a IA: a proposta já diz tudo o que será
/// gravado, e uma volta a mais só para redigir a pergunta seria silêncio para
/// quem espera (e uma chance de a IA dizer que já guardou).
abstract final class ProposalAnswer {
  static const _oneByOne = 'Vamos uma coisa de cada vez.';

  /// A resposta com a primeira de [proposals]. O que já foi gravado na mesma
  /// pergunta, em [actions], é dito antes. Na voz, [gate] já confirmou as
  /// gravações, e só a pergunta sai ([isVoice]).
  static AssistantAnswer of(
    List<Proposal> proposals,
    List<AssistantAction> actions, {
    required SpokenGate? gate,
    required bool isVoice,
  }) {
    final live = gate != null && !gate.isClosed ? gate : null;
    final alreadyHeard = live != null && isVoice;
    final text = [
      if (!alreadyHeard)
        for (final action in actions) WriteReceipt.of(action),
      if (proposals.length > 1) _oneByOne,
      proposals.first.question,
    ].join(' ');
    live?.tell(text);
    return AssistantAnswer(
      text: live?.told ?? text,
      actions: actions,
      proposal: proposals.first,
    );
  }
}
