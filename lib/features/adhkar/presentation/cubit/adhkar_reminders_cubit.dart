import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../domain/adhkar.dart';

enum AdhkarReminderNotice { saved, permissionDenied, failed }

class AdhkarRemindersState extends Equatable {
  const AdhkarRemindersState({
    this.reminders = const {},
    this.loading = true,
    this.notice,
  });

  final Map<AdhkarPeriod, AdhkarReminder> reminders;
  final bool loading;
  final AdhkarReminderNotice? notice;

  AdhkarReminder of(AdhkarPeriod p) =>
      reminders[p] ?? AdhkarReminder.defaults(p);

  @override
  List<Object?> get props => [reminders, loading, notice];
}

/// Settings of the morning and evening reminders.
class AdhkarRemindersCubit extends Cubit<AdhkarRemindersState> {
  AdhkarRemindersCubit(this._repository) : super(const AdhkarRemindersState());

  final AdhkarRepository _repository;

  Future<void> load() async {
    final map = <AdhkarPeriod, AdhkarReminder>{};
    for (final p in AdhkarPeriod.values) {
      final r = await _repository.getReminder(p);
      map[p] = switch (r) {
        Success(:final data) => data,
        Failed() => AdhkarReminder.defaults(p),
      };
    }
    if (!isClosed) emit(AdhkarRemindersState(reminders: map, loading: false));
  }

  /// [reminder] carries the localized notification texts.
  Future<void> save(AdhkarReminder reminder) async {
    final previous = state.reminders;
    emit(
      AdhkarRemindersState(
        reminders: {...previous, reminder.period: reminder},
        loading: false,
      ),
    );
    final allowed = reminder.enabled
        ? await _repository.ensurePermission()
        : true;
    final result = await _repository.saveReminder(reminder);
    if (isClosed) return;
    emit(
      AdhkarRemindersState(
        reminders: switch (result) {
          Success() => state.reminders,
          Failed() => previous,
        },
        loading: false,
        notice: switch (result) {
          Failed() => AdhkarReminderNotice.failed,
          Success() when !allowed => AdhkarReminderNotice.permissionDenied,
          Success() => AdhkarReminderNotice.saved,
        },
      ),
    );
  }
}
