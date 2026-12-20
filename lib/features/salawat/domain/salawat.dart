import 'package:equatable/equatable.dart';

import '../../../core/error/api_result.dart';

/// The action in `intentions.json` with the intentions of salawat.
const salawatCategoryId = 'salawat';

/// How many times salawat was sent on the Prophet ﷺ.
class SalawatCount extends Equatable {
  const SalawatCount({
    required this.today,
    required this.total,
    this.goal = defaultGoal,
  });

  static const zero = SalawatCount(today: 0, total: 0);

  /// The daily goal until the server sets another.
  static const defaultGoal = 100;

  final int today;
  final int total;

  /// The suggested daily amount; counting goes on past it.
  final int goal;

  double get fraction => (today / goal).clamp(0.0, 1.0);
  bool get goalReached => today >= goal;

  SalawatCount copyWith({int? today, int? total}) => SalawatCount(
    today: today ?? this.today,
    total: total ?? this.total,
    goal: goal,
  );

  @override
  List<Object?> get props => [today, total, goal];
}

abstract interface class SalawatRepository {
  Future<ApiResult<SalawatCount>> getCount();

  /// Adds [times] to today's count and returns the new count.
  Future<ApiResult<SalawatCount>> add(int times);
}
