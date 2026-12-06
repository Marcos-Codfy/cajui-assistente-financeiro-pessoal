import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_action.dart';
import 'package:meta/meta.dart';

/// Os estados da tela "Leitura das notificações" (BL-134). A tela faz
/// `switch` exaustivo: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class NoticeHealthState {
  const new();
}

/// Ainda perguntando ao aparelho.
final class NoticeHealthLoading extends NoticeHealthState {
  /// Cria o estado.
  const new();
}

/// O aparelho não tem leitor de notificações (a web).
final class NoticeHealthUnsupported extends NoticeHealthState {
  /// Cria o estado.
  const new();
}

/// O retrato pronto, com as frases já escritas.
final class NoticeHealthReady extends NoticeHealthState {
  /// Cria o estado.
  const new({
    required this.status,
    required this.explanation,
    required this.action,
    required this.showAutostart,
    required this.batteryFree,
    required this.lines,
  });

  /// "Funcionando", "Parada" ou "Desligada".
  final String status;

  /// O que isso quer dizer, numa frase.
  final String explanation;

  /// O que fazer agora; `null` quando está tudo certo.
  final NoticeHealthAction? action;

  /// Se mostra o atalho do início automático (aparelhos da Xiaomi).
  final bool showAutostart;

  /// Se o sistema já está proibido de pôr o app para dormir.
  final bool batteryFree;

  /// O diário, já em frases: "05/12, 14:32 · Nubank · Lançado".
  final List<String> lines;
}
