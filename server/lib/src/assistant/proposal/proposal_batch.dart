import 'package:domain/domain.dart';
import 'package:meta/meta.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';

/// As propostas abertas numa conversa: uma, ou várias pedidas de uma vez
/// (RN-1204). O sim vale para todas; o toque num cartão, só para ele.
@immutable
final class ProposalBatch {
  /// Cria o conjunto. [proposals] nunca é vazio.
  const new(this.proposals);

  /// As propostas, na ordem em que foram pedidas.
  final List<Proposal> proposals;

  /// O identificador do conjunto, que vai com o "Guardar tudo". Com uma só, é
  /// o dela.
  String get id => proposals.length == 1
      ? first.id
      : 'lote:${[for (final each in proposals) each.id].join('+')}';

  /// A primeira.
  Proposal get first => proposals.first;

  /// A primeira a que ainda falta um dado.
  Proposal? get incomplete =>
      proposals.where((each) => !each.isComplete).firstOrNull;

  /// O que a Juju pergunta agora: o dado que falta, ou se pode gravar.
  String get question {
    if (proposals.length == 1) return first.question;
    final names = _listed([for (final each in proposals) each.subject]);
    final gap = incomplete;
    final ask = gap == null
        ? _confirm
        : '${gap.subject}: ${_lowered(gap.missing.first.question)}';
    return 'Preparei ${proposals.length}: $names. $ask';
  }

  String get _confirm =>
      switch ({for (final each in proposals) each.kind}.toList()) {
        [ProposalKind.save] => 'Posso guardar tudo?',
        [ProposalKind.correct] => 'Posso corrigir tudo?',
        [ProposalKind.remove] => 'Posso apagar tudo?',
        _ => 'Posso confirmar tudo?',
      };

  /// A proposta [id]; `null` quando não está aqui.
  Proposal? find(String id) =>
      proposals.where((each) => each.id == id).firstOrNull;

  /// O conjunto sem as de [ids]; `null` quando não resta nenhuma.
  ProposalBatch? without(Set<String> ids) {
    final left = [
      for (final each in proposals)
        if (!ids.contains(each.id)) each,
    ];
    return left.isEmpty ? null : ProposalBatch(left);
  }

  /// O conjunto com [fresh] no lugar da de id [id].
  ProposalBatch replacing(String id, Proposal fresh) => ProposalBatch([
    for (final each in proposals)
      if (each.id == id) fresh else each,
  ]);

  /// O conjunto depois de a IA refazer [fresh]. Quando cada uma corrige uma
  /// das abertas, só ela muda, e as outras continuam esperando; senão, é um
  /// pedido novo e toma o lugar de tudo.
  ProposalBatch absorbing(ProposalBatch fresh) {
    if (proposals.length == 1) return fresh;
    var now = this;
    for (final each in fresh.proposals) {
      final old = now.proposals.where((o) => _isSame(o, each)).firstOrNull;
      if (old == null) return fresh;
      now = now.replacing(old.id, each);
    }
    return now;
  }

  static bool _isSame(Proposal a, Proposal b) =>
      a.request?.name == b.request?.name &&
      PossibleDuplicate.normalize(a.subject) ==
          PossibleDuplicate.normalize(b.subject);

  /// As propostas como vão para a IA (RN-1171).
  Map<String, Object?> toContext() => proposals.length == 1
      ? {'proposta_aberta': first.toContext()}
      : {
          'propostas_abertas': [for (final each in proposals) each.toContext()],
        };

  /// Os campos da resposta. `proposta` é o que o app de ontem lê; `propostas`
  /// traz a ficha de cada uma.
  Map<String, Object?> toJson() => {
    'proposta': first.toJson(),
    'propostas': [for (final each in proposals) each.toFormJson()],
    'lote': id,
  };

  static String _listed(List<String> names) =>
      '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';

  static String _lowered(String text) =>
      '${text[0].toLowerCase()}${text.substring(1)}';
}
