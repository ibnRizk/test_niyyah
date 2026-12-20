import 'dart:math';

import 'entities/intention.dart';

/// Pure rules for which intention or action to surface, kept apart from I/O
/// so they are easy to test.
abstract final class IntentionPicker {
  /// A random intention of the action that fits [time], never [excludeId]
  /// when another one exists. Falls back to every built-in intention.
  static Intention? forTime(
    List<IntentionCategory> categories,
    DateTime time,
    Random random, {
    String? excludeId,
  }) {
    final slotId = categoryIdForTime(time);
    List<Intention> pool(bool Function(IntentionCategory) where) => [
      for (final c in categories.where(where))
        ...c.intentions.where((i) => !i.isCustom),
    ];
    var candidates = pool((c) => c.id == slotId);
    if (candidates.isEmpty) candidates = pool((_) => true);
    if (candidates.isEmpty) return null;
    final others = candidates.where((i) => i.id != excludeId).toList();
    final from = others.isEmpty ? candidates : others;
    return from[random.nextInt(from.length)];
  }

  /// The action that usually fits this time of day.
  static String categoryIdForTime(DateTime time) {
    final h = time.hour;
    if (h >= 4 && h < 9) return 'day';
    if (h >= 9 && h < 12) return 'work';
    if (h >= 12 && h < 15) return 'food';
    if (h >= 15 && h < 18) return 'study';
    if (h >= 18 && h < 21) return 'family';
    return 'sleep';
  }
}
