import '../../../core/services/notification_service.dart';
import '../domain/adhkar.dart';

class NotificationAdhkarScheduler implements AdhkarReminderScheduler {
  NotificationAdhkarScheduler(this._notifications);
  final NotificationService _notifications;

  static String _id(AdhkarPeriod p) => 'adhkar_${p.name}';

  @override
  Future<bool> ensurePermission() => _notifications.requestPermission();

  @override
  Future<void> schedule(AdhkarReminder r) => _notifications.scheduleDaily(
    id: _id(r.period),
    title: r.title,
    body: r.body,
    hour: r.hour,
    minute: r.minute,
    payload: {'type': 'adhkar', 'period': r.period.name},
  );

  @override
  Future<void> cancel(AdhkarPeriod period) =>
      _notifications.cancel(_id(period));
}
