import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/intentions/domain/entities/intention.dart';
import 'package:niyyah/features/intentions/domain/intention_picker.dart';

Intention intention(String id, {bool custom = false, String cat = 'food'}) =>
    Intention(
      id: id,
      categoryId: cat,
      title: LocalizedText.same(id),
      isCustom: custom,
    );

IntentionCategory category(List<Intention> intentions, {String id = 'food'}) =>
    IntentionCategory(
      id: id,
      icon: 'food',
      tone: 'amber',
      title: const LocalizedText.same('food'),
      moment: const LocalizedText.same(''),
      intro: const LocalizedText.same(''),
      intentions: intentions,
    );

void main() {
  group('forTime', () {
    // 13:00 falls in the food slot.
    final lunch = DateTime(2026, 12, 17, 13);

    test('returns null when there are no intentions', () {
      expect(IntentionPicker.forTime(const [], lunch, Random(1)), isNull);
    });

    test('picks from the action that fits the time', () {
      final cats = [
        category([intention('s1', cat: 'sleep')], id: 'sleep'),
        category([intention('f1'), intention('f2')]),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final picked = IntentionPicker.forTime(cats, lunch, Random(seed))!;
        expect(picked.categoryId, 'food');
      }
    });

    test('falls back to every action when the slot has none', () {
      final cats = [
        category([intention('s1', cat: 'sleep')], id: 'sleep'),
      ];
      expect(IntentionPicker.forTime(cats, lunch, Random(1))!.id, 's1');
    });

    test('never returns the excluded intention when another exists', () {
      final cats = [
        category([intention('a'), intention('b')]),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final picked = IntentionPicker.forTime(
          cats,
          lunch,
          Random(seed),
          excludeId: 'a',
        );
        expect(picked!.id, 'b');
      }
    });

    test('keeps the only intention even when excluded', () {
      final cats = [
        category([intention('a')]),
      ];
      expect(
        IntentionPicker.forTime(cats, lunch, Random(1), excludeId: 'a')!.id,
        'a',
      );
    });

    test('never picks a custom intention', () {
      final cats = [
        category([intention('mine', custom: true), intention('a')]),
      ];
      for (var seed = 0; seed < 20; seed++) {
        expect(IntentionPicker.forTime(cats, lunch, Random(seed))!.id, 'a');
      }
    });
  });

  group('categoryIdForTime', () {
    String at(int hour) =>
        IntentionPicker.categoryIdForTime(DateTime(2026, 12, 17, hour));

    test('maps each part of the day', () {
      expect(at(4), 'day');
      expect(at(8), 'day');
      expect(at(9), 'work');
      expect(at(12), 'food');
      expect(at(15), 'study');
      expect(at(18), 'family');
      expect(at(21), 'sleep');
      expect(at(2), 'sleep');
    });
  });
}
