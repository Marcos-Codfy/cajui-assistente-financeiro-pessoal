import 'package:meta/meta.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';

/// Uma linha do cartão de confirmação: "Vencimento", "dia 10".
typedef ProposalLine = ({String label, String value});

/// Uma mudança no cadastro que espera o sim da pessoa (RN-1170).
///
/// Cartão, parcela, dívida e conta fixa mudam os números de muitos meses. Por
/// isso a ferramenta só monta a proposta, e quem grava é o sim, por
/// [commit], sem passar pela IA de novo: o que foi mostrado é o que se grava.
@immutable
final class Proposal {
  /// Cria a proposta.
  const new({
    required this.id,
    required this.kind,
    required this.title,
    required this.lines,
    required this.question,
    required this.commit,
    this.request,
  });

  /// O identificador, que o app devolve ao confirmar pelo botão.
  final String id;

  /// Se guarda, corrige ou apaga.
  final ProposalKind kind;

  /// O título do cartão: "Cartão novo".
  final String title;

  /// O que será gravado, campo a campo.
  final List<ProposalLine> lines;

  /// O que a Juju escreve e fala: curto, terminando numa pergunta.
  final String question;

  /// Grava. Confere tudo de novo, porque o livro pode ter mudado entre a
  /// pergunta e o sim, e lança a recusa quando já não cabe.
  final Future<AssistantAction> Function() commit;

  /// O pedido da IA que gerou a proposta: é o que ela repete, corrigido,
  /// quando a pessoa muda um detalhe.
  final ToolCall? request;

  /// A mesma proposta, com o pedido [call] que a gerou.
  Proposal askedBy(ToolCall call) => Proposal(
    id: id,
    kind: kind,
    title: title,
    lines: lines,
    question: question,
    commit: commit,
    request: call,
  );

  /// A proposta como vai para o app, no campo `proposta`.
  Map<String, Object?> toJson() => {
    'id': id,
    'titulo': title,
    'linhas': [
      for (final (:label, :value) in lines) {'rotulo': label, 'valor': value},
    ],
    'acao': kind.wire,
  };

  /// A proposta como vai para a IA enquanto está aberta (RN-1171).
  Map<String, Object?> toContext() => {
    ...toJson(),
    'ferramenta': ?request?.name,
    'argumentos': ?request?.arguments,
    'como_mudar':
        'nada foi gravado ainda. Se a pessoa mudar um detalhe, chame a mesma '
        'ferramenta com todos os argumentos, já corrigidos. Quem grava é o '
        'sim dela, e não você',
  };
}
