import 'package:cajui/src/features/notifications/application/notice_event.dart';
import 'package:cajui/src/features/notifications/application/notice_health.dart';
import 'package:cajui/src/features/notifications/application/notice_health_report.dart';
import 'package:cajui/src/features/notifications/application/notification_providers.dart';
import 'package:cajui/src/features/notifications/infrastructure/notice_health_codec.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_action.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_state.dart';
import 'package:cajui/src/features/notifications/presentation/notice_health/notice_health_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_notice_device.dart';

/// A tela "Leitura das notificações" (BL-134): o que ela diz para cada
/// estado do leitor, e o diário vindo do lado nativo.
void main() {
  late _FakeHealth health;
  late FakeNoticeDevice device;
  late ProviderContainer container;

  setUp(() {
    health = _FakeHealth();
    device = FakeNoticeDevice();
    container = ProviderContainer(
      overrides: [
        noticeHealthProvider.overrideWithValue(health),
        notificationAccessProvider.overrideWithValue(device),
      ],
    );
  });
  tearDown(() => container.dispose());

  Future<NoticeHealthState> settle() async {
    container.listen(noticeHealthViewModelProvider, (_, _) {});
    await container.read(noticeHealthViewModelProvider.notifier).refresh();
    final state = container.read(noticeHealthViewModelProvider);
    return state;
  }

  test('sem leitor (web), diz que só existe no Android', () async {
    health.current = null;

    expect(await settle(), isA<NoticeHealthUnsupported>());
  });

  test('sem acesso: "Desligada", e o botão leva a dar o acesso', () async {
    health.current = _report(granted: false, connected: false);

    final state = await settle() as NoticeHealthReady;
    expect(state.status, 'Desligada');
    expect(state.action, NoticeHealthAction.grant);

    await container
        .read(noticeHealthViewModelProvider.notifier)
        .act(NoticeHealthAction.grant);
    expect(device.settingsOpened, 1);
  });

  test('acesso dado e leitor derrubado pelo sistema: "Parada", e Religar '
      'pede ao sistema', () async {
    health.current = _report(granted: true, connected: false);

    final state = await settle() as NoticeHealthReady;
    expect(state.status, 'Parada');
    expect(state.action, NoticeHealthAction.rebind);

    await container
        .read(noticeHealthViewModelProvider.notifier)
        .act(NoticeHealthAction.rebind);
    expect(health.rebinds, 1);
  });

  test('ligado: "Funcionando", sem botão; o início automático só aparece '
      'na Xiaomi', () async {
    health.current = _report(granted: true, connected: true, xiaomi: true);

    final state = await settle() as NoticeHealthReady;
    expect(state.status, 'Funcionando');
    expect(state.action, isNull);
    expect(state.showAutostart, isTrue);
  });

  test('o diário vira frases com a hora, o banco e o desfecho', () async {
    health.current = _report(
      granted: true,
      connected: true,
      events: [
        NoticeEvent(
          at: DateTime(2026, 12, 5, 9, 7),
          code: 'recorded',
          bank: 'com.nu.production',
        ),
        NoticeEvent(at: DateTime(2026, 12, 5, 8), code: 'connected', bank: ''),
      ],
    );

    final state = await settle() as NoticeHealthReady;
    expect(state.lines, [
      '05/12, 09:07 · Nubank · Lançado',
      '05/12, 08:00 · Leitura ligada',
    ]);
  });

  test('o codec aceita o que o lado nativo manda e descarta linha '
      'quebrada', () {
    final report = NoticeHealthCodec.decode({
      'granted': true,
      'connected': false,
      'batteryFree': true,
      'xiaomi': false,
      'log': [
        {'at': 0, 'event': 'queued', 'bank': 'com.nu.production'},
        {'event': 'sem hora'},
        'lixo',
      ],
    });

    expect(report!.granted, isTrue);
    expect(report.connected, isFalse);
    expect(report.events.single.code, 'queued');
    expect(NoticeHealthCodec.decode('não é mapa'), isNull);
  });
}

NoticeHealthReport _report({
  required bool granted,
  required bool connected,
  bool xiaomi = false,
  List<NoticeEvent> events = const [],
}) => NoticeHealthReport(
  granted: granted,
  connected: connected,
  batteryFree: false,
  xiaomi: xiaomi,
  events: events,
);

final class _FakeHealth implements NoticeHealth {
  NoticeHealthReport? current;
  int rebinds = 0;

  @override
  Future<NoticeHealthReport?> report() async => current;

  @override
  Future<void> rebind() async => rebinds++;

  @override
  Future<void> openAutostart() async {}

  @override
  Future<void> openBattery() async {}
}
