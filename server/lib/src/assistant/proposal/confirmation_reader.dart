import 'package:domain/domain.dart';
import 'package:server/src/assistant/proposal/confirmation_reply.dart';
import 'package:server/src/assistant/proposal/proposal_kind.dart';

/// Lê o "sim" e o "não" de uma proposta, sem IA (RN-1171).
///
/// A regra é estreita: a frase **inteira** precisa ser de palavras de
/// confirmação. "Sim, mas o valor é 130" tem um sim no começo e não é um
/// sim, porque gravaria o valor errado. Na dúvida a frase segue para a IA,
/// que no máximo pergunta de novo.
abstract final class ConfirmationReader {
  static const _yes = {
    'sim', 's', 'ss', 'pode', 'podes', 'isso', 'confirma', 'confirmo', //
    'confirmar', 'confirmado', 'ok', 'okay', 'certo', 'certinho', 'beleza', //
    'blz', 'claro', 'bora', 'manda', 'exato', 'exatamente', 'perfeito', //
    'correto', 'aham', 'uhum', 'positivo', 'fechado', 'combinado', 'quero', //
  };

  /// Os verbos que só confirmam a ação que nomeiam: "apaga" diante de uma
  /// proposta de guardar é outro pedido, e não um sim.
  static const Map<ProposalKind, Set<String>> _verbs = {
    ProposalKind.save: {
      'guarda', 'guardar', 'salva', 'salvar', 'cadastra', 'cadastrar', //
      'registra', 'registrar', 'grava', 'gravar', 'anota', 'anotar', //
    },
    ProposalKind.correct: {
      'corrige', 'corrigir', 'muda', 'mudar', 'troca', 'trocar', 'altera', //
      'alterar', 'atualiza', 'atualizar', 'salva', 'salvar', 'guarda', //
      'guardar', 'grava', 'gravar', //
    },
    ProposalKind.remove: {
      'apaga', 'apagar', 'exclui', 'excluir', 'remove', 'remover', 'tira', //
      'tirar', 'encerra', 'encerrar', 'deleta', 'deletar', //
    },
  };

  static const _no = {
    'nao', 'n', 'cancela', 'cancelar', 'deixa', 'esquece', 'negativo', //
    'desisto', 'desisti', 'nem', 'pare', 'parar', //
  };

  static const _filler = {
    'juju', 'por', 'favor', 'pfv', 'mesmo', 'ai', 'la', 'pra', 'para', 'ta', //
    'esta', 'e', 'tudo', 'bem', 'com', 'certeza', 'obrigado', 'obrigada', //
    'valeu', 'ser', 'agora', 'melhor', 'precisa', 'assim', 'o', 'a', //
    'os', 'as', 'todos', 'todas', 'ambos', 'ambas', //
  };

  /// O que [text] responde a uma proposta do tipo [kind].
  static ConfirmationReply read(String text, ProposalKind kind) {
    if (text.contains('?')) return ConfirmationReply.other;
    final words = _wordsOf(text);
    final verbs = _verbs[kind]!;
    final known = words.every(
      (word) =>
          _yes.contains(word) ||
          _no.contains(word) ||
          _filler.contains(word) ||
          verbs.contains(word),
    );
    if (!known) return ConfirmationReply.other;
    if (words.any(_no.contains)) return ConfirmationReply.no;
    return words.any((word) => _yes.contains(word) || verbs.contains(word))
        ? ConfirmationReply.yes
        : ConfirmationReply.other;
  }

  /// As palavras sem acento nem pontuação. O número fica, porque "sim, 130"
  /// precisa deixar de ser um sim.
  static List<String> _wordsOf(String text) => [
    for (final word in text.toLowerCase().split(_separators))
      if (word.isNotEmpty) _plain(word),
  ];

  static final _separators = RegExp(r'[^\p{L}\d]+', unicode: true);

  static String _plain(String word) {
    final plain = PossibleDuplicate.normalize(word);
    return plain.isEmpty ? word : plain;
  }
}
