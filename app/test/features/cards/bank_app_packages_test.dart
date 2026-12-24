import 'dart:io';

import 'package:cajui/src/features/cards/application/bank_app_packages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('todo app de banco procurado está declarado no manifesto: sem isso o '
      'Android responde que ele não existe', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    for (final name in BankAppPackages.all) {
      expect(manifest, contains('<package android:name="$name"/>'));
    }
  });
}
