import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// O que o assistente fez no livro ao responder: lançou, cancelou,
/// registrou renda (ADR-021). Vem do servidor, separado do texto — é o que
/// deixa a tela oferecer "Desfazer" sem adivinhar nada a partir da frase.
@immutable
final class AssistantActionDone {
  /// Cria a ação.
  const new({
    required this.kind,
    required this.id,
    required this.label,
    required this.amountCents,
    this.debtId,
  });

  /// Lê a ação de [json], como vem da API.
  factory fromJson(Map<String, Object?> json) => AssistantActionDone(
    kind: json['kind'] as String? ?? '',
    id: json['id'] as String? ?? '',
    label: json['label'] as String? ?? '',
    amountCents: json['amountCents'] as int? ?? 0,
    debtId: json['debtId'] as String?,
  );

  /// O que foi: `recorded`, `cancelled`, `income`, `paidDown`, `balance`,
  /// `settled`, `goal`, `saved` ou `note`.
  final String kind;

  /// O identificador do lançamento ou do recebimento.
  final String id;

  /// A descrição, como a tela a mostra.
  final String label;

  /// O valor, em centavos.
  final int amountCents;

  static const _undoable = {'recorded', 'paidDown', 'settled', 'saved', 'note'};

  /// Se dá para desfazer daqui. Cancelar não se desfaz (RN-208), renda se
  /// corrige no plano, e saldo e meta têm tela própria.
  bool get isUndoable => _undoable.contains(kind) || retired != null;

  /// Se quem desfaz é a Juju, a pedido: a versão de antes está no servidor.
  bool get isUndoneByAsking => const {
    'cardCorrected',
    'installmentCorrected',
    'debtCorrected',
    'billCorrected',
    'billRemoved',
  }.contains(kind);

  /// O cadastro que esta ação criou ou apagou: desfazer é tirá-lo ou
  /// devolvê-lo. Nulo nas outras ações.
  ({RetiredKind kind, bool wasRemoved})? get retired => switch (kind) {
    'cardSaved' => (kind: RetiredKind.card, wasRemoved: false),
    'cardRemoved' => (kind: RetiredKind.card, wasRemoved: true),
    'debtSaved' ||
    'installmentSaved' => (kind: RetiredKind.debt, wasRemoved: false),
    'debtRemoved' ||
    'installmentRemoved' => (kind: RetiredKind.debt, wasRemoved: true),
    _ => null,
  };

  /// A dívida que o lançamento abateu, no `paidDown`: desfazer devolve o
  /// saldo dela também (BL-117).
  final String? debtId;
}
