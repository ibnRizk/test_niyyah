import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/intentions/presentation/widgets/category_visuals.dart';

void main() {
  final data =
      jsonDecode(File('assets/data/intentions.json').readAsStringSync())
          as Map<String, dynamic>;
  final categories = (data['categories'] as List).cast<Map<String, dynamic>>();

  test('includes the fasting and dhikr actions', () {
    final ids = categories.map((c) => c['id']).toList();
    expect(ids, containsAll(['fasting', 'dhikr', 'salawat']));
  });

  test('every category has a known icon', () {
    for (final c in categories) {
      expect(
        categoryIcon(c['icon'] as String),
        isNot(categoryIcon('unknown')),
        reason: '${c['id']}',
      );
    }
  });

  test('intention ids are unique and each has evidence', () {
    final ids = <String>{};
    for (final c in categories) {
      for (final i in (c['intentions'] as List).cast<Map<String, dynamic>>()) {
        expect(ids.add(i['id'] as String), isTrue, reason: '${i['id']}');
        final evidence = i['evidence'] as Map<String, dynamic>;
        expect((evidence['text'] as String).isNotEmpty, isTrue);
      }
    }
  });
}
