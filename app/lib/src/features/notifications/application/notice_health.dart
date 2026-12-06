import 'package:cajui/src/features/notifications/application/notice_health_report.dart';

/// A saúde da leitura das notificações do banco (BL-134), como o lado
/// nativo a vê: o acesso, o leitor ligado agora, a bateria e o diário.
abstract interface class NoticeHealth {
  /// O retrato de agora; `null` onde não há leitor (web, teste).
  Future<NoticeHealthReport?> report();

  /// Pede ao sistema para religar o leitor.
  Future<void> rebind();

  /// Abre a tela de início automático (Xiaomi) ou a do app.
  Future<void> openAutostart();

  /// Pede ao sistema para não pôr o Cajui para dormir.
  Future<void> openBattery();
}
