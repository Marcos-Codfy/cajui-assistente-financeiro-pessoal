import 'dart:io';

import 'package:cajui/src/features/notifications/application/notice_outcome.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BL-152 · todo código que o lado nativo anota tem frase na tela', () {
    final folder = Directory(
      'android/app/src/main/kotlin/app/cajui/notifications',
    );
    final call = RegExp(r'NoticeLog\.add\(\s*\w+,\s*"([a-z-]+)"');
    final codes = {
      for (final file in folder.listSync().whereType<File>())
        for (final match in call.allMatches(file.readAsStringSync()))
          match.group(1)!,
    };

    expect(codes, containsAll(['connected', 'disconnected', 'silent']));
    for (final code in codes) {
      expect(NoticeOutcome.describe(code), isNot(code), reason: code);
    }
  });
}
