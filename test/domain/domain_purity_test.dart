import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garante que `lib/domain` permanece Dart puro: sem Flutter nem plugins.
void main() {
  test('domain não importa Flutter nem pacotes externos', () {
    final externalPackage = RegExp(r"import\s+'package:(?!terco_virtual/)");
    final platformLib = RegExp(r"import\s+'dart:(ui|html|io)'");
    final offenders = <String>[];

    for (final entity in Directory('lib/domain').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final content = entity.readAsStringSync();
      if (externalPackage.hasMatch(content) || platformLib.hasMatch(content)) {
        offenders.add(entity.path);
      }
    }

    expect(offenders, isEmpty, reason: 'Imports proibidos em: $offenders');
  });
}
