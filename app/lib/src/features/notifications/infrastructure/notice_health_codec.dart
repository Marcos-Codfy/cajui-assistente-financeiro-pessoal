import 'package:cajui/src/features/notifications/application/notice_event.dart';
import 'package:cajui/src/features/notifications/application/notice_health_report.dart';

/// Lê o retrato da leitura que o lado nativo manda pelo canal (BL-134).
abstract final class NoticeHealthCodec {
  /// O retrato em [raw]; `null` quando não tem a forma esperada.
  static NoticeHealthReport? decode(Object? raw) {
    if (raw is! Map) return null;
    final log = raw['log'];
    return NoticeHealthReport(
      granted: raw['granted'] == true,
      connected: raw['connected'] == true,
      batteryFree: raw['batteryFree'] == true,
      xiaomi: raw['xiaomi'] == true,
      events: [
        if (log is List)
          for (final line in log) ?_event(line),
      ],
    );
  }

  static NoticeEvent? _event(Object? line) {
    if (line is! Map) return null;
    final at = line['at'];
    final code = line['event'];
    if (at is! int || code is! String) return null;
    final bank = line['bank'];
    return NoticeEvent(
      at: DateTime.fromMillisecondsSinceEpoch(at),
      code: code,
      bank: bank is String ? bank : '',
    );
  }
}
