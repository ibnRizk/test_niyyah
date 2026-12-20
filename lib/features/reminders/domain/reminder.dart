import 'package:equatable/equatable.dart';

import '../../../core/error/api_result.dart';

class Reminder extends Equatable {
  const Reminder({
    this.id,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    this.enabled = true,
    this.categoryId,
  });

  final String? id;
  final String title;
  final String body;
  final int hour;
  final int minute;
  final bool enabled;

  /// The action whose intentions open when the notification is tapped.
  final String? categoryId;

  Reminder copyWith({
    String? id,
    String? title,
    String? body,
    int? hour,
    int? minute,
    bool? enabled,
    String? categoryId,
  }) => Reminder(
    id: id ?? this.id,
    title: title ?? this.title,
    body: body ?? this.body,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    enabled: enabled ?? this.enabled,
    categoryId: categoryId ?? this.categoryId,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    hour,
    minute,
    enabled,
    categoryId,
  ];
}

/// Schedules the daily notification of a reminder (implemented by the
/// notification service).
abstract interface class ReminderScheduler {
  /// Asks for notification permission; returns whether it is granted.
  Future<bool> ensurePermission();
  Future<void> schedule(Reminder reminder);
  Future<void> cancel(String reminderId);
}

abstract interface class RemindersRepository {
  Future<ApiResult<List<Reminder>>> getAll();

  /// Inserts or updates, and (re)schedules or cancels its notification.
  Future<ApiResult<Reminder>> save(Reminder reminder);

  Future<ApiResult<void>> delete(String id);

  /// Whether reminders can notify; asks the user the first time.
  Future<bool> ensurePermission();

  /// Schedules every enabled reminder again, e.g. after the time zone or
  /// the stored data changed. Does not ask for permission.
  Future<void> rescheduleAll();
}
