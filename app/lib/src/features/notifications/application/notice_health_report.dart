import 'package:cajui/src/features/notifications/application/notice_event.dart';
import 'package:meta/meta.dart';

/// O retrato da leitura das notificações num instante (BL-134).
@immutable
final class NoticeHealthReport {
  /// Cria o retrato.
  const new({
    required this.granted,
    required this.connected,
    required this.batteryFree,
    required this.xiaomi,
    required this.events,
  });

  /// Se a pessoa deu o acesso às notificações.
  final bool granted;

  /// Se o leitor está ligado agora.
  final bool connected;

  /// Se o sistema está proibido de pôr o app para dormir.
  final bool batteryFree;

  /// Se o aparelho é da Xiaomi (Poco, Redmi), que desliga o início
  /// automático.
  final bool xiaomi;

  /// O diário, do mais novo para o mais antigo.
  final List<NoticeEvent> events;
}
