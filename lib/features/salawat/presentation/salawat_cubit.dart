import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/api_result.dart';
import '../domain/salawat.dart';

class SalawatState extends Equatable {
  const SalawatState({
    this.count = SalawatCount.zero,
    this.justReachedGoal = false,
    this.saveFailed = false,
  });

  final SalawatCount count;

  /// The tap that reached the daily goal, for a stronger haptic.
  final bool justReachedGoal;
  final bool saveFailed;

  @override
  List<Object?> get props => [count, justReachedGoal, saveFailed];
}

/// The salawat counter on the home screen.
class SalawatCubit extends Cubit<SalawatState> {
  SalawatCubit(this._repository) : super(const SalawatState());

  final SalawatRepository _repository;

  Future<void> load() async {
    final result = await _repository.getCount();
    if (isClosed) return;
    if (result case Success(:final data)) emit(SalawatState(count: data));
  }

  /// Counts one salawat at once, then saves it.
  Future<void> tap() async {
    final before = state.count;
    final optimistic = before.copyWith(
      today: before.today + 1,
      total: before.total + 1,
    );
    emit(
      SalawatState(
        count: optimistic,
        justReachedGoal: !before.goalReached && optimistic.goalReached,
      ),
    );
    final result = await _repository.add(1);
    if (isClosed || result is Success) return;
    // Undo this tap only; later taps keep their own count.
    final now = state.count;
    emit(
      SalawatState(
        count: now.copyWith(today: now.today - 1, total: now.total - 1),
        saveFailed: true,
      ),
    );
  }
}
