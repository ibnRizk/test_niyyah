import '../../intentions/domain/entities/intention.dart';
import '../domain/app_config.dart';

/// Reads a `GET /config` body. A missing or malformed field keeps its
/// default, so one bad value never takes the app down.
abstract final class AppConfigJson {
  static AppConfig parse(Map<String, dynamic> json) {
    const d = AppConfig.defaults;
    final update = _map(json['update']);
    final maintenance = _map(json['maintenance']);
    final features = _map(json['features']);
    final reminder = _map(_map(json['adhkar'])['reminder']);
    final goal = _int(_map(json['salawat'])['daily_goal']);
    final preselected = _int(_map(json['intentions'])['preselected']);
    final email = _map(json['contact'])['support_email'];

    return AppConfig(
      android: _release(update['android']),
      ios: _release(update['ios']),
      updateMessage: _text(update['message']),
      maintenance: maintenance['enabled'] == true,
      maintenanceMessage: _text(maintenance['message']),
      features: AppFeatures(
        adhkar: _flag(features['adhkar']),
        salawat: _flag(features['salawat']),
        reminders: _flag(features['reminders']),
        customIntentions: _flag(features['custom_intentions']),
        homeWidget: _flag(features['home_widget']),
      ),
      salawatDailyGoal: goal != null && goal >= 1 && goal <= 100000
          ? goal
          : d.salawatDailyGoal,
      preselectedIntentions: preselected != null && preselected >= 0
          ? preselected
          : d.preselectedIntentions,
      adhkarReminders: {
        for (final MapEntry(:key, :value) in d.adhkarReminders.entries)
          key: _time(reminder[key]) ?? value,
      },
      reminderSuggestions: _suggestions(_map(json['reminders'])['suggestions']),
      supportEmail: email is String && email.contains('@')
          ? email
          : d.supportEmail,
    );
  }

  static PlatformRelease _release(Object? json) {
    final m = _map(json);
    final url = m['store_url'];
    final uri = url is String ? Uri.tryParse(url) : null;
    return PlatformRelease(
      minVersion: AppVersion.tryParse(m['min_version'] as String?),
      latestVersion: AppVersion.tryParse(m['latest_version'] as String?),
      // Only web links: the app opens this in the store or a browser.
      storeUrl: uri != null && (uri.isScheme('https') || uri.isScheme('http'))
          ? url as String
          : null,
    );
  }

  static List<ReminderSuggestion> _suggestions(Object? json) {
    if (json is! List) return AppConfig.defaults.reminderSuggestions;
    return [
      for (final item in json)
        if (item is Map<String, dynamic>)
          if ((item['category'], _time(item['time'])) case (
            final String id,
            final DayTime t,
          ))
            (categoryId: id, hour: t.hour, minute: t.minute),
    ];
  }

  /// `HH:mm`, 24-hour.
  static DayTime? _time(Object? value) {
    if (value is! String) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
    if (m == null) return null;
    final hour = int.parse(m[1]!);
    final minute = int.parse(m[2]!);
    if (hour > 23 || minute > 59) return null;
    return (hour: hour, minute: minute);
  }

  static LocalizedText? _text(Object? json) {
    final m = _map(json);
    final ar = m['ar'];
    final en = m['en'];
    if (ar is! String || ar.trim().isEmpty) return null;
    return LocalizedText(
      ar: ar,
      en: en is String && en.trim().isNotEmpty ? en : ar,
    );
  }

  /// Features stay on unless the server says `false`.
  static bool _flag(Object? value) => value != false;

  static int? _int(Object? value) => value is int ? value : null;

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};
}
