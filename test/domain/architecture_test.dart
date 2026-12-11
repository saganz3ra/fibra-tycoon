import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// RNF01: o domínio é Dart puro. Se alguém importar Flutter em lib/domain,
/// este teste quebra antes do code review.
void main() {
  test('lib/domain não importa Flutter nem outras camadas', () {
    final dir = Directory('lib/domain');
    expect(dir.existsSync(), isTrue, reason: 'rode a partir da raiz do projeto');

    final forbidden = RegExp(
      r'''^\s*(import|export)\s+['"](package:flutter|package:flutter_riverpod|package:shared_preferences|package:fibra_tycoon/(application|infrastructure|presentation))''',
    );

    final offenders = <String>[];
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (forbidden.hasMatch(lines[i])) {
          offenders.add('${entity.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
