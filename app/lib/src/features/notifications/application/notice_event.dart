import 'package:meta/meta.dart';

/// Uma linha do diário da leitura das notificações (BL-134): quando, o quê
/// e de qual banco. Nunca valor nem texto (RN-797).
@immutable
final class NoticeEvent {
  /// Cria a linha.
  const new({required this.at, required this.code, required this.bank});

  /// Quando aconteceu.
  final DateTime at;

  /// O código do desfecho (`NoticeOutcome`).
  final String code;

  /// O pacote do banco; vazio para os eventos do próprio leitor.
  final String bank;
}
