import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/journal/domain/entities/journal_entry.dart';
import 'package:niyyah/features/journal/domain/journey_calculator.dart';

JournalEntry entry(DateTime at, {String category = 'food', int n = 2}) =>
    JournalEntry(
      categoryId: category,
      intentionIds: List.generate(n, (i) => 'i$i'),
      createdAt: at,
    );

void main() {
  final now = DateTime(2026, 12, 17, 20);

  test('no entries gives an empty journey', () {
    final stats = JourneyCalculator.compute(const [], now);
    expect(stats.streak, 0);
    expect(stats.week, hasLength(7));
    expect(stats.weekIntentions, 0);
    expect(stats.today, isEmpty);
  });

  test('streak counts consecutive days ending today', () {
    final stats = JourneyCalculator.compute([
      entry(DateTime(2026, 12, 17, 8)),
      entry(DateTime(2026, 12, 16, 8)),
      entry(DateTime(2026, 12, 15, 8)),
      entry(DateTime(2026, 12, 13, 8)), // gap on the 14th
    ], now);
    expect(stats.streak, 3);
  });

  test('streak still counts from yesterday when today is empty', () {
    final stats = JourneyCalculator.compute([
      entry(DateTime(2026, 12, 16, 8)),
      entry(DateTime(2026, 12, 15, 8)),
    ], now);
    expect(stats.streak, 2);
  });

  test('streak breaks when yesterday and today are empty', () {
    final stats = JourneyCalculator.compute([
      entry(DateTime(2026, 12, 15, 8)),
    ], now);
    expect(stats.streak, 0);
  });

  test('week totals only include the last seven days', () {
    final stats = JourneyCalculator.compute([
      entry(DateTime(2026, 12, 17, 8), n: 3),
      entry(DateTime(2026, 12, 11, 8), n: 2),
      entry(DateTime(2026, 12, 10, 8), n: 5), // eight days ago
    ], now);
    expect(stats.weekIntentions, 5);
    expect(stats.weekActions, 2);
    expect(stats.week.first.day, DateTime(2026, 12, 11));
    expect(stats.week.last.intentions, 3);
  });

  test('top categories are sorted by count', () {
    final stats = JourneyCalculator.compute([
      entry(DateTime(2026, 12, 17, 8), category: 'work'),
      entry(DateTime(2026, 12, 17, 9), category: 'food'),
      entry(DateTime(2026, 12, 16, 9), category: 'food'),
    ], now);
    expect(stats.topCategories.first, const CategoryCount('food', 2));
  });

  test('today lists newest entries first', () {
    final early = entry(DateTime(2026, 12, 17, 7));
    final late = entry(DateTime(2026, 12, 17, 19));
    final stats = JourneyCalculator.compute([early, late], now);
    expect(stats.today, [late, early]);
  });
}
