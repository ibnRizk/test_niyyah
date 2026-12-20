import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> load(String code) =>
    jsonDecode(File('lang/$code.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('Arabic and English have the same keys', () {
    final ar = load('ar').keys.toSet();
    final en = load('en').keys.toSet();
    expect(ar.difference(en), isEmpty, reason: 'missing in en');
    expect(en.difference(ar), isEmpty, reason: 'missing in ar');
  });

  test('every key used in lib exists in the translations', () {
    final keys = load('ar').keys.toSet();
    final used = <String>{};
    final pattern = RegExp(r"""tr\(\s*'([a-z0-9_]+)'""");
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        final code = f
            .readAsLinesSync()
            .where((l) => !l.trimLeft().startsWith('//'))
            .join('\n');
        used.addAll(pattern.allMatches(code).map((m) => m.group(1)!));
      }
    }
    expect(used.difference(keys), isEmpty);
  });
}
