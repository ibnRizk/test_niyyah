import '../../../core/services/notification_service.dart';
import '../domain/reminder.dart';

class NotificationReminderScheduler implements ReminderScheduler {
  NotificationReminderScheduler(this._notifications);
  final NotificationService _notifications;

  @override
  Future<bool> ensurePermission() => _notifications.requestPermission();

  @override
  Future<void> schedule(Reminder reminder) => _notifications.scheduleDaily(
    id: reminder.id!,
    title: reminder.title,
    body: reminder.body,
    hour: reminder.hour,
    minute: reminder.minute,
    payload: {
      'type': 'reminder',
      if (reminder.categoryId != null) 'category_id': reminder.categoryId,
    },
  );

  @override
  Future<void> cancel(String reminderId) => _notifications.cancel(reminderId);
}
