import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/failures.dart';
import '../../intentions/domain/entities/intention.dart';
import '../../intentions/domain/repositories/intentions_repository.dart';
import '../domain/reminder.dart';

enum RemindersStatus { loading, ready, error }

/// One-off messages for the screen to show.
enum RemindersNotice { none, saved, permissionDenied, failed }

class RemindersState extends Equatable {
  const RemindersState({
    this.status = RemindersStatus.loading,
    this.reminders = const [],
    this.categories = const [],
    this.notice = RemindersNotice.none,
    this.failure,
  });

  final RemindersStatus status;
  final List<Reminder> reminders;
  final List<IntentionCategory> categories;
  final RemindersNotice notice;
  final Failure? failure;

  IntentionCategory? categoryOf(String? id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  RemindersState copyWith({
    RemindersStatus? status,
    List<Reminder>? reminders,
    List<IntentionCategory>? categories,
    RemindersNotice? notice,
    Failure? failure,
  }) => RemindersState(
    status: status ?? this.status,
    reminders: reminders ?? this.reminders,
    categories: categories ?? this.categories,
    notice: notice ?? RemindersNotice.none,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, reminders, categories, notice, failure];
}

class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(this._reminders, this._intentions)
    : super(const RemindersState());

  final RemindersRepository _reminders;
  final IntentionsRepository _intentions;

  Future<void> load() async {
    final reminders = await _reminders.getAll();
    final categories = await _intentions.getCategories();
    if (isClosed) return;
    switch (reminders) {
      case Success(:final data):
        emit(
          state.copyWith(
            status: RemindersStatus.ready,
            reminders: data,
            categories: categories is Success<List<IntentionCategory>>
                ? categories.data
                : const [],
          ),
        );
      case Failed(:final failure):
        emit(state.copyWith(status: RemindersStatus.error, failure: failure));
    }
  }

  Future<void> save(Reminder reminder) async {
    final granted = !reminder.enabled || await _reminders.ensurePermission();
    final result = await _reminders.save(reminder);
    if (isClosed) return;
    switch (result) {
      case Success():
        await _reload(
          granted ? RemindersNotice.saved : RemindersNotice.permissionDenied,
        );
      case Failed():
        emit(state.copyWith(notice: RemindersNotice.failed));
    }
  }

  Future<void> setEnabled(Reminder reminder, bool enabled) =>
      save(reminder.copyWith(enabled: enabled));

  /// Removes the row at once (the list swipes it away), then restores the
  /// list if deleting fails.
  Future<void> delete(String id) async {
    final before = state.reminders;
    emit(state.copyWith(reminders: before.where((r) => r.id != id).toList()));
    final result = await _reminders.delete(id);
    if (isClosed) return;
    if (result is Failed) {
      emit(state.copyWith(reminders: before, notice: RemindersNotice.failed));
    }
  }

  Future<void> _reload(RemindersNotice notice) async {
    final result = await _reminders.getAll();
    if (isClosed) return;
    if (result case Success(:final data)) {
      emit(state.copyWith(reminders: data, notice: notice));
    }
  }
}
