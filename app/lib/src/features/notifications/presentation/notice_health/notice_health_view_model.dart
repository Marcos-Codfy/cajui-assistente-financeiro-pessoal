import 'dart:async';

import 'package:cajui/src/features/notifications/application/notice_event.dart';
import 'package:cajui/src/features/notifications/application/notice_health_report.dart';
import 'package:cajui/src/features/notifications/application/notice_outcome.dart';
import 'package:cajui/src/features/notifications/application/notification_providers.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_action.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da tela "Leitura das notificações" (ADR-002, BL-134).
///
/// Pergunta ao aparelho como está a leitura e escreve as frases: a tela
/// só desenha. Cada botão pede ao sistema e, na volta, pergunta de novo.
class NoticeHealthViewModel extends Notifier<NoticeHealthState> {
  /// Quantas linhas do diário a tela mostra.
  static const maxLines = 20;

  @override
  NoticeHealthState build() {
    unawaited(refresh());
    return const NoticeHealthLoading();
  }

  /// Pergunta de novo ao aparelho.
  Future<void> refresh() async {
    final report = await ref.read(noticeHealthProvider).report();
    if (!ref.mounted) return;
    state = report == null ? const NoticeHealthUnsupported() : _ready(report);
  }

  /// O botão principal: dar o acesso ou religar.
  Future<void> act(NoticeHealthAction action) async {
    switch (action) {
      case NoticeHealthAction.grant:
        await ref.read(notificationAccessProvider).openSettings();
      case NoticeHealthAction.rebind:
        await ref.read(noticeHealthProvider).rebind();
    }
    await refresh();
  }

  /// Abre o início automático da Xiaomi.
  Future<void> openAutostart() =>
      ref.read(noticeHealthProvider).openAutostart();

  /// Pede bateria sem restrição.
  Future<void> openBattery() => ref.read(noticeHealthProvider).openBattery();

  static NoticeHealthReady _ready(NoticeHealthReport report) {
    final (status, explanation, action) = _status(report);
    return NoticeHealthReady(
      status: status,
      explanation: explanation,
      action: action,
      showAutostart: report.xiaomi,
      batteryFree: report.batteryFree,
      lines: [for (final event in report.events.take(maxLines)) _line(event)],
    );
  }

  static (String, String, NoticeHealthAction?) _status(
    NoticeHealthReport report,
  ) {
    if (!report.granted) {
      return (
        'Desligada',
        'Dê o acesso às notificações para o Cajui ler os avisos do banco.',
        NoticeHealthAction.grant,
      );
    }
    if (!report.connected) {
      return (
        'Parada',
        'O acesso está dado, mas o sistema desligou a leitura para poupar '
            'bateria. Toque em Religar.',
        NoticeHealthAction.rebind,
      );
    }
    return ('Funcionando', 'O Cajui está ouvindo os avisos do banco.', null);
  }

  static String _line(NoticeEvent event) {
    final bank = BankApp.ofPackage(event.bank)?.label;
    return [
      _when(event.at),
      ?bank,
      NoticeOutcome.describe(event.code),
    ].join(' · ');
  }

  static String _when(DateTime at) {
    String two(int value) => '$value'.padLeft(2, '0');
    return '${two(at.day)}/${two(at.month)}, ${two(at.hour)}:${two(at.minute)}';
  }
}

/// O ViewModel da tela. Descartado ao fechar: cada abertura pergunta de
/// novo.
final NotifierProvider<NoticeHealthViewModel, NoticeHealthState>
noticeHealthViewModelProvider = NotifierProvider.autoDispose(
  NoticeHealthViewModel.new,
);
