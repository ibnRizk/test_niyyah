import 'package:equatable/equatable.dart';

/// One "نويت": the intentions called up before one action.
class JournalEntry extends Equatable {
  const JournalEntry({
    this.id,
    required this.categoryId,
    required this.intentionIds,
    required this.createdAt,
  });

  final int? id;
  final String categoryId;
  final List<String> intentionIds;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, categoryId, intentionIds, createdAt];
}

/// One day of the last week, oldest first.
class DayActivity extends Equatable {
  const DayActivity({required this.day, required this.intentions});
  final DateTime day;
  final int intentions;
  bool get active => intentions > 0;

  @override
  List<Object?> get props => [day, intentions];
}

class CategoryCount extends Equatable {
  const CategoryCount(this.categoryId, this.count);
  final String categoryId;
  final int count;

  @override
  List<Object?> get props => [categoryId, count];
}

class JourneyStats extends Equatable {
  const JourneyStats({
    required this.streak,
    required this.week,
    required this.weekIntentions,
    required this.weekActions,
    required this.topCategories,
    required this.today,
  });

  static const empty = JourneyStats(
    streak: 0,
    week: [],
    weekIntentions: 0,
    weekActions: 0,
    topCategories: [],
    today: [],
  );

  /// Consecutive days with at least one entry, ending today (or yesterday,
  /// so the streak is not lost before the user's first action of the day).
  final int streak;

  /// The last seven days, oldest first, today last.
  final List<DayActivity> week;
  final int weekIntentions;
  final int weekActions;

  /// Actions of the last seven days by count, highest first.
  final List<CategoryCount> topCategories;

  /// Today's entries, newest first.
  final List<JournalEntry> today;

  int get todayIntentions =>
      today.fold(0, (sum, e) => sum + e.intentionIds.length);

  double get intentionsPerAction =>
      weekActions == 0 ? 0 : weekIntentions / weekActions;

  @override
  List<Object?> get props => [
    streak,
    week,
    weekIntentions,
    weekActions,
    topCategories,
    today,
  ];
}
