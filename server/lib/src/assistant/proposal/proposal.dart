import 'package:meta/meta.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/proposal/proposal_field.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';

/// Uma linha do cartão de confirmação: "Vencimento", "dia 10".
typedef ProposalLine = ({String label, String value});

/// A ficha de uma proposta: os campos que o app deixa preencher com um toque,
/// os que ainda faltam e como refazer a proposta com um valor novo.
typedef ProposalForm = ({
  List<ProposalField> fields,
  List<ProposalField> missing,
  Proposal Function(Map<String, Object?> values) refill,
});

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
    this.form,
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

  /// A ficha, no cadastro novo; nulo quando não há o que completar.
  final ProposalForm? form;

  /// Os dados que ainda faltam. Enquanto houver um, o sim não grava.
  List<ProposalField> get missing => form?.missing ?? const [];

  /// Se já dá para gravar.
  bool get isComplete => missing.isEmpty;

  /// Se todos os [values] são campos desta ficha e cabem neles.
  bool accepts(Map<String, Object?> values) {
    final fields = form?.fields ?? const <ProposalField>[];
    return values.isNotEmpty &&
        values.entries.every(
          (each) => fields.any(
            (field) => field.name == each.key && field.accepts(each.value),
          ),
        );
  }

  /// De quem é a proposta, para citar numa lista: "Nubank".
  String get subject {
    final said = request?.arguments;
    final name = said?['nome'] ?? said?['credor'] ?? said?['descricao'];
    return name is String && name.trim().isNotEmpty ? name.trim() : title;
  }

  /// A mesma proposta com as partes dadas trocadas.
  Proposal copyWith({
    String? id,
    List<ProposalLine>? lines,
    String? question,
    ToolCall? request,
    ProposalForm? form,
  }) => Proposal(
    id: id ?? this.id,
    kind: kind,
    title: title,
    lines: lines ?? this.lines,
    question: question ?? this.question,
    commit: commit,
    request: request ?? this.request,
    form: form ?? this.form,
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

  /// A proposta com a ficha, para o app que sabe preenchê-la (RN-1202).
  Map<String, Object?> toFormJson() => {
    ...toJson(),
    'ferramenta': ?request?.name,
    'campos': [
      for (final field in form?.fields ?? const <ProposalField>[])
        field.toJson(request?.arguments[field.name]),
    ],
    'faltando': [for (final field in missing) field.name],
  };

  /// A proposta como vai para a IA enquanto está aberta (RN-1171).
  Map<String, Object?> toContext() => {
    ...toJson(),
    'ferramenta': ?request?.name,
    'argumentos': ?request?.arguments,
    if (!isComplete) 'falta': [for (final field in missing) field.name],
    'como_mudar':
        'nada foi gravado ainda. Se a pessoa mudar ou completar um detalhe, '
        'chame a mesma ferramenta com todos os argumentos, já corrigidos. '
        'Quem grava é o sim dela, e não você',
  };
}
