import '../../../core/utils/date_utils.dart';
import 'entities/journal_entry.dart';

/// Builds [JourneyStats] from raw entries. Pure, so it is unit-tested.
abstract final class JourneyCalculator {
  static JourneyStats compute(List<JournalEntry> entries, DateTime now) {
    final today = dayOf(now);
    final perDay = <DateTime, int>{};
    for (final e in entries) {
      final d = dayOf(e.createdAt);
      perDay[d] = (perDay[d] ?? 0) + e.intentionIds.length;
    }

    var streak = 0;
    var cursor = perDay.containsKey(today)
        ? today
        : today.subtract(const Duration(days: 1));
    while (perDay.containsKey(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    final week = [
      for (var i = 6; i >= 0; i--)
        () {
          final d = DateTime(today.year, today.month, today.day - i);
          return DayActivity(day: d, intentions: perDay[d] ?? 0);
        }(),
    ];

    final weekStart = week.first.day;
    final weekEntries = entries
        .where((e) => !e.createdAt.isBefore(weekStart))
        .toList();
    final counts = <String, int>{};
    for (final e in weekEntries) {
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }
    final top =
        counts.entries.map((e) => CategoryCount(e.key, e.value)).toList()
          ..sort((a, b) => b.count.compareTo(a.count));

    final todayEntries =
        entries.where((e) => isSameDay(e.createdAt, today)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return JourneyStats(
      streak: streak,
      week: week,
      weekIntentions: weekEntries.fold(
        0,
        (sum, e) => sum + e.intentionIds.length,
      ),
      weekActions: weekEntries.length,
      topCategories: top,
      today: todayEntries,
    );
  }
}
