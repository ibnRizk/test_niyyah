import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../../core/error/failures.dart';
import '../../../journal/domain/entities/journal_entry.dart';
import '../../../journal/domain/repositories/journal_repository.dart';
import '../../domain/entities/intention.dart';
import '../../domain/intention_picker.dart';
import '../../domain/repositories/intentions_repository.dart';

sealed class HomeState extends Equatable {
  const HomeState();
  @override
  List<Object?> get props => [];
}

final class HomeLoading extends HomeState {
  const HomeLoading();
}

final class HomeError extends HomeState {
  const HomeError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.message];
}

final class HomeLoaded extends HomeState {
  const HomeLoaded({
    required this.categories,
    required this.intentionOfDay,
    required this.suggested,
    required this.stats,
  });

  final List<IntentionCategory> categories;
  final Intention? intentionOfDay;

  /// The action that fits the current time, shown first.
  final IntentionCategory? suggested;
  final JourneyStats stats;

  IntentionCategory? categoryOf(Intention intention) {
    for (final c in categories) {
      if (c.id == intention.categoryId) return c;
    }
    return null;
  }

  /// Actions for the quick grid, the suggested one first.
  List<IntentionCategory> get quickActions {
    final s = suggested;
    final rest = categories.where((c) => c.id != s?.id);
    return [?s, ...rest];
  }

  HomeLoaded copyWith({
    Intention? intentionOfDay,
    IntentionCategory? suggested,
    JourneyStats? stats,
  }) => HomeLoaded(
    categories: categories,
    intentionOfDay: intentionOfDay ?? this.intentionOfDay,
    suggested: suggested ?? this.suggested,
    stats: stats ?? this.stats,
  );

  @override
  List<Object?> get props => [categories, intentionOfDay, suggested, stats];
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this._intentions,
    this._journal, {
    DateTime Function()? clock,
    Random? random,
    Duration slotCheck = const Duration(minutes: 1),
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random(),
       super(const HomeLoading()) {
    _sub = _journal.changes.listen((_) => refreshStats());
    _librarySub = _intentions.libraryChanges.listen((_) => load(quiet: true));
    _ticker = Timer.periodic(slotCheck, (_) => refreshSlot());
  }

  final IntentionsRepository _intentions;
  final JournalRepository _journal;
  final DateTime Function() _clock;
  final Random _random;
  late final StreamSubscription<void> _sub;
  late final StreamSubscription<void> _librarySub;
  late final Timer _ticker;

  /// The time slot the shown intention was picked for.
  String? _slot;

  /// [quiet] keeps the current screen up while new content loads.
  Future<void> load({bool quiet = false}) async {
    if (!quiet) emit(const HomeLoading());
    final result = await _intentions.getCategories();
    if (isClosed) return;
    switch (result) {
      case Failed(:final failure):
        emit(HomeError(failure));
      case Success(data: final categories):
        final now = _clock();
        _slot = IntentionPicker.categoryIdForTime(now);
        final stats = await _stats();
        if (isClosed) return;
        emit(
          HomeLoaded(
            categories: categories,
            intentionOfDay: IntentionPicker.forTime(categories, now, _random),
            suggested: _categoryOf(categories, _slot),
            stats: stats,
          ),
        );
    }
  }

  /// Records "نويت" for the shown intention, then shows another one at once.
  /// Returns false when it could not be recorded.
  Future<bool> intend() async {
    final s = state;
    if (s is! HomeLoaded) return false;
    final current = s.intentionOfDay;
    if (current == null) return false;
    _next(excludeId: current.id);
    final result = await _journal.log(
      categoryId: current.categoryId,
      intentionIds: [current.id],
    );
    return result is Success;
  }

  /// Picks a new intention when the time moves into another action.
  void refreshSlot() {
    final slot = IntentionPicker.categoryIdForTime(_clock());
    if (slot != _slot) _next();
  }

  void _next({String? excludeId}) {
    final s = state;
    if (s is! HomeLoaded || isClosed) return;
    final now = _clock();
    _slot = IntentionPicker.categoryIdForTime(now);
    emit(
      s.copyWith(
        intentionOfDay: IntentionPicker.forTime(
          s.categories,
          now,
          _random,
          excludeId: excludeId,
        ),
        suggested: _categoryOf(s.categories, _slot),
      ),
    );
  }

  static IntentionCategory? _categoryOf(
    List<IntentionCategory> categories,
    String? id,
  ) => categories.where((c) => c.id == id).firstOrNull;

  Future<void> refreshStats() async {
    if (state is! HomeLoaded) return;
    final stats = await _stats();
    // Read the state again: the intention may have changed meanwhile.
    final s = state;
    if (isClosed || s is! HomeLoaded) return;
    emit(s.copyWith(stats: stats));
  }

  Future<JourneyStats> _stats() async => switch (await _journal.getStats()) {
    Success(:final data) => data,
    Failed() => JourneyStats.empty,
  };

  @override
  Future<void> close() {
    _ticker.cancel();
    _sub.cancel();
    _librarySub.cancel();
    return super.close();
  }
}
