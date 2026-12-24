import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:design_system/src/components/voice_orb/voice_orb_motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

/// O orbe da conversa por voz (06/12/2026): troca de estado escorrendo,
/// voz suavizada, toque, leitor de tela e o nível de movimento.
void main() {
  group('movimento', () {
    test('trocar de estado não pula: o peso chega aos poucos', () {
      final motion = VoiceOrbMotion()
        ..advance(
          1 / 60,
          mood: CajuiVoiceMood.thinking,
          targetLevel: 0,
          pointerTarget: null,
        );
      expect(motion.think, greaterThan(0));
      expect(motion.think, lessThan(0.05));
      expect(motion.listen, 0);

      for (var frame = 0; frame < 300; frame++) {
        motion.advance(
          1 / 60,
          mood: CajuiVoiceMood.thinking,
          targetLevel: 0,
          pointerTarget: null,
        );
      }
      expect(motion.think, greaterThan(0.99));
      motion.dispose();
    });

    test('a mesma troca leva o mesmo tempo a 60 ou a 120 quadros', () {
      final slow = VoiceOrbMotion();
      final fast = VoiceOrbMotion();
      for (var i = 0; i < 30; i++) {
        slow.advance(
          1 / 60,
          mood: CajuiVoiceMood.speaking,
          targetLevel: 1,
          pointerTarget: null,
        );
        fast
          ..advance(
            1 / 120,
            mood: CajuiVoiceMood.speaking,
            targetLevel: 1,
            pointerTarget: null,
          )
          ..advance(
            1 / 120,
            mood: CajuiVoiceMood.speaking,
            targetLevel: 1,
            pointerTarget: null,
          );
      }
      expect(fast.speak, closeTo(slow.speak, 1e-6));
      expect(fast.level, closeTo(slow.level, 1e-6));
      expect(fast.time, closeTo(slow.time, 1e-9));
    });

    test('a voz sobe rápido e desce devagar: o orbe não murcha entre '
        'palavras', () {
      final motion = VoiceOrbMotion()
        ..advance(
          0.1,
          mood: CajuiVoiceMood.listening,
          targetLevel: 1,
          pointerTarget: null,
        );
      final rose = motion.level;
      motion.advance(
        0.1,
        mood: CajuiVoiceMood.listening,
        targetLevel: 0,
        pointerTarget: null,
      );
      final fell = rose - motion.level;
      expect(rose, greaterThan(0.4));
      expect(fell, lessThan(rose / 2));
    });

    test('voz acima de 1 conta como 1, e o dedo some quando sai', () {
      final motion = VoiceOrbMotion();
      for (var i = 0; i < 120; i++) {
        motion.advance(
          1 / 60,
          mood: CajuiVoiceMood.listening,
          targetLevel: 7,
          pointerTarget: const Offset(0.5, 0),
        );
      }
      expect(motion.level, lessThanOrEqualTo(1));
      expect(motion.pointer!.dx, closeTo(0.5, 1e-3));

      motion.advance(
        1 / 60,
        mood: CajuiVoiceMood.listening,
        targetLevel: 0,
        pointerTarget: null,
      );
      expect(motion.pointer, isNull);
    });
  });

  testWidgets('o toque chega, e o leitor de tela ouve o rótulo como botão', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        SizedBox.square(
          dimension: 240,
          child: CajuiVoiceOrb(
            mood: CajuiVoiceMood.speaking,
            level: 0.6,
            semanticLabel: 'Juju falando. Toque para interromper.',
            onTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byType(CajuiVoiceOrb));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(CajuiVoiceOrb)),
      matchesSemantics(
        label: 'Juju falando. Toque para interromper.',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('o orbe continua vivo em qualquer nível de movimento', (
    tester,
  ) async {
    for (final level in MotionLevel.values) {
      await tester.pumpWidget(
        host(
          const SizedBox.square(
            dimension: 200,
            child: CajuiVoiceOrb(
              mood: CajuiVoiceMood.listening,
              semanticLabel: 'Ouvindo',
            ),
          ),
          theme: CajuiThemeData.light().withMotionLevel(level),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  });

  group('desenhos (07/12/2026)', () {
    test('quem não escolheu vê as Fitas de luz', () {
      expect(CajuiVoiceOrbStyle.standard, CajuiVoiceOrbStyle.ribbons);
    });

    test('todo desenho tem o shader declarado no pubspec, um para cada', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final assets = CajuiVoiceOrbStyle.values.map((style) => style.asset);
      expect(assets.toSet(), hasLength(CajuiVoiceOrbStyle.values.length));
      for (final asset in assets) {
        final local = asset.replaceFirst('packages/design_system/', '');
        expect(pubspec, contains('- $local'), reason: asset);
        expect(File(local).existsSync(), isTrue, reason: asset);
      }
    });

    testWidgets('trocar de desenho com o orbe na tela não quebra nada', (
      tester,
    ) async {
      for (final style in [
        ...CajuiVoiceOrbStyle.values,
        CajuiVoiceOrbStyle.standard,
      ]) {
        await tester.pumpWidget(
          host(
            SizedBox.square(
              dimension: 200,
              child: CajuiVoiceOrb(
                mood: CajuiVoiceMood.speaking,
                style: style,
                semanticLabel: 'Falando',
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: style.name);
      }
    });
  });

  testWidgets('a vez na conversa passa pelo evento próprio dela', (
    tester,
  ) async {
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: CajuiFeedbackScope.of(context).voiceTurn,
            child: const SizedBox.square(key: Key('turn'), dimension: 50),
          ),
        ),
        feedback: feedback,
      ),
    );
    await tester.tap(find.byKey(const Key('turn')));
    expect(feedback.calls, ['voiceTurn']);
  });
}
