import 'package:server/src/assistant/proposal/confirmation_reader.dart';
import 'package:server/src/assistant/proposal/confirmation_reply.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';
import 'package:test/test.dart';

void main() {
  group('RN-1171 · o sim é a frase inteira', () {
    void reads(
      ConfirmationReply reply,
      List<String> phrases, [
      ProposalKind kind = ProposalKind.save,
    ]) {
      for (final phrase in phrases) {
        test('"$phrase" é ${reply.name} para ${kind.name}', () {
          expect(ConfirmationReader.read(phrase, kind), reply);
        });
      }
    }

    reads(ConfirmationReply.yes, [
      'sim', 'Sim.', 'pode', 'isso', 'guarda', 'confirma', 'Pode sim, Juju', //
      'isso mesmo', 'ok', 'SIM', 'sim, pode guardar', 'tá certo', //
      'sim, todos', 'pode guardar todos', 'sim, guarda tudo', //
    ]);
    reads(ConfirmationReply.no, [
      'não', 'cancela', 'nao', 'deixa pra lá', 'melhor não', 'não, cancela', //
    ]);
    reads(ConfirmationReply.other, [
      'sim, mas o valor é 130', 'sim, 130', 'não, vence dia 12', 'sim?', //
      'quanto eu tenho?', 'apaga', '', '...', 'sim e apaga o outro cartão', //
      'por favor', 'isso foi ontem', 'todos',
    ]);
    reads(ConfirmationReply.yes, ['apaga', 'pode apagar'], ProposalKind.remove);
    reads(ConfirmationReply.other, ['guarda'], ProposalKind.remove);
  });
}
