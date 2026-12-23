import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/coach/coach_note_kind.dart';
import 'package:meta/meta.dart';

/// Uma anotação da Juju: um combinado ou algo que ela deve lembrar
/// (RN-1150).
///
/// Só entra o que a pessoa disse ou aceitou, e tudo aparece numa tela em que
/// dá para apagar. Apagar é gravar a versão [isClosed]: o registro só cresce.
@immutable
final class CoachNote {
  /// Cria a anotação.
  const new({
    required this.id,
    required this.kind,
    required this.text,
    required this.definedAt,
    this.reviewOn,
    this.isClosed = false,
    this.wasKept,
  });

  /// O maior texto: uma frase, e não um diário.
  static const maxText = 80;

  /// Quantas anotações abertas cabem na conversa.
  static const maxOpen = 30;

  /// O identificador.
  final String id;

  /// Combinado ou lembrança.
  final CoachNoteKind kind;

  /// A frase.
  final String text;

  /// O dia de conferir o combinado; nulo na lembrança.
  final LocalDate? reviewOn;

  /// Se foi encerrada ou apagada.
  final bool isClosed;

  /// Se o combinado foi cumprido; nulo enquanto não se sabe.
  final bool? wasKept;

  /// Quando esta versão foi definida.
  final DateTime definedAt;

  /// A mesma anotação encerrada em [at], cumprida ou não.
  CoachNote closed(DateTime at, {bool? kept}) => CoachNote(
    id: id,
    kind: kind,
    text: text,
    definedAt: at,
    reviewOn: reviewOn,
    isClosed: true,
    wasKept: kept,
  );

  /// Se já chegou o dia de conferir em [today].
  bool isDueOn(LocalDate today) {
    final on = reviewOn;
    return !isClosed && on != null && !on.isAfter(today);
  }
}
