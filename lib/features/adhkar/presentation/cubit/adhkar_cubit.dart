import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../../core/error/failures.dart';
import '../../domain/adhkar.dart';

enum AdhkarNotice { saveFailed }

sealed class AdhkarState extends Equatable {
  const AdhkarState();
  @override
  List<Object?> get props => [];
}

final class AdhkarLoading extends AdhkarState {
  const AdhkarLoading();
}

final class AdhkarError extends AdhkarState {
  const AdhkarError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class AdhkarReady extends AdhkarState {
  const AdhkarReady({
    required this.adhkar,
    required this.progress,
    this.justCompleted,
    this.notice,
  });

  final List<Dhikr> adhkar;
  final WirdProgress progress;

  /// The dhikr whose count was just reached, so the list can move on.
  final String? justCompleted;
  final AdhkarNotice? notice;

  int get done => progress.doneCount(adhkar);
  int get total => adhkar.length;
  bool get complete => progress.isComplete(adhkar);
  double get fraction => progress.fraction(adhkar);

  /// The first dhikr not yet finished, in list order.
  Dhikr? get next => adhkar.where((d) => !progress.isDone(d)).firstOrNull;

  AdhkarReady copyWith({
    WirdProgress? progress,
    String? justCompleted,
    AdhkarNotice? notice,
  }) => AdhkarReady(
    adhkar: adhkar,
    progress: progress ?? this.progress,
    justCompleted: justCompleted,
    notice: notice,
  );

  @override
  List<Object?> get props => [adhkar, progress, justCompleted, notice];
}

/// One wird being said: counts each tap and keeps today's progress.
class AdhkarCubit extends Cubit<AdhkarState> {
  AdhkarCubit(this._repository, this.period) : super(const AdhkarLoading());

  final AdhkarRepository _repository;
  final AdhkarPeriod period;

  Future<void> load() async {
    emit(const AdhkarLoading());
    final adhkar = await _repository.getAdhkar(period);
    final progress = await _repository.getProgress(period);
    if (isClosed) return;
    switch ((adhkar, progress)) {
      case (Success(data: final a), Success(data: final p)):
        emit(AdhkarReady(adhkar: a, progress: p));
      case (Failed(:final failure), _) || (_, Failed(:final failure)):
        emit(AdhkarError(failure));
    }
  }

  /// Counts one repetition; does nothing once the dhikr is complete.
  Future<void> tap(String dhikrId) async {
    final s = state;
    if (s is! AdhkarReady) return;
    final dhikr = s.adhkar.where((d) => d.id == dhikrId).firstOrNull;
    if (dhikr == null || s.progress.isDone(dhikr)) return;
    final count = s.progress.countOf(dhikrId) + 1;
    await _set(s, dhikrId, count, completed: count >= dhikr.count);
  }

  /// Starts one dhikr over.
  Future<void> resetDhikr(String dhikrId) async {
    final s = state;
    if (s is! AdhkarReady) return;
    await _set(s, dhikrId, 0, completed: false);
  }

  Future<void> resetAll() async {
    final s = state;
    if (s is! AdhkarReady) return;
    emit(s.copyWith(progress: WirdProgress(period: period)));
    final result = await _repository.resetProgress(period);
    if (!isClosed && result is Failed) await load();
  }

  /// Updates the screen first, then saves; a failed save is reported.
  Future<void> _set(
    AdhkarReady s,
    String dhikrId,
    int count, {
    required bool completed,
  }) async {
    final updated = s.copyWith(
      progress: s.progress.withCount(dhikrId, count),
      justCompleted: completed ? dhikrId : null,
    );
    emit(updated);
    final result = await _repository.saveCount(period, dhikrId, count);
    if (isClosed || result is! Failed) return;
    final now = state;
    if (now is AdhkarReady) emit(now.copyWith(notice: AdhkarNotice.saveFailed));
  }
}
