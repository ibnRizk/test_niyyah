import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/sync/data/app_config_json.dart';
import 'package:niyyah/features/sync/domain/app_config.dart';

AppVersion v(String s) => AppVersion.tryParse(s)!;

void main() {
  group('AppVersion', () {
    test('reads major.minor.patch and ignores the build', () {
      expect(AppVersion.tryParse('1.2.3+45'), const AppVersion(1, 2, 3));
    });

    test('is null for text that is not a version', () {
      expect(AppVersion.tryParse('latest'), isNull);
      expect(AppVersion.tryParse(null), isNull);
    });

    test('compares numbers, not text', () {
      expect(v('1.10.0').compareTo(v('1.9.9')), greaterThan(0));
      expect(v('1.0.0') < v('1.0.1'), isTrue);
    });
  });

  group('updateFor', () {
    final config = AppConfig(
      android: PlatformRelease(
        minVersion: v('1.2.0'),
        latestVersion: v('1.4.0'),
        storeUrl: 'https://play.google.com/store/apps/details?id=x',
      ),
    );

    test('below the minimum the update is required', () {
      expect(
        config.updateFor(platform: 'android', current: v('1.1.9')),
        isA<UpdateRequired>(),
      );
    });

    test('between the minimum and the latest an update is offered', () {
      expect(
        config.updateFor(platform: 'android', current: v('1.3.0')),
        UpdateAvailable(
          version: v('1.4.0'),
          storeUrl: 'https://play.google.com/store/apps/details?id=x',
        ),
      );
    });

    test('the latest version is up to date', () {
      expect(
        config.updateFor(platform: 'android', current: v('1.4.0')),
        const UpToDate(),
      );
    });

    test('another platform follows its own versions', () {
      expect(
        config.updateFor(platform: 'ios', current: v('1.0.0')),
        const UpToDate(),
      );
    });

    test('an unknown app version never blocks', () {
      expect(
        config.updateFor(platform: 'android', current: null),
        const UpToDate(),
      );
    });
  });

  group('AppConfigJson', () {
    test('reads the body documented in docs/API.md', () {
      final config = AppConfigJson.parse({
        'update': {
          'android': {
            'min_version': '1.0.0',
            'latest_version': '1.1.0',
            'store_url': 'https://play.google.com/x',
          },
          'ios': {
            'min_version': '1.0.0',
            'latest_version': '1.0.0',
            'store_url': null,
          },
          'message': {'ar': 'حدّث', 'en': 'Update'},
        },
        'maintenance': {
          'enabled': true,
          'message': {'ar': 'صيانة', 'en': ''},
        },
        'features': {'adhkar': false, 'salawat': true},
        'salawat': {'daily_goal': 33},
        'intentions': {'preselected': 1},
        'adhkar': {
          'reminder': {
            'morning': '05:15',
            'evening': '16:45',
            'sleep': '23:00',
          },
        },
        'reminders': {
          'suggestions': [
            {'category': 'food', 'time': '13:30'},
          ],
        },
        'contact': {'support_email': 'help@example.com'},
      });

      expect(config.android.latestVersion, v('1.1.0'));
      expect(config.ios.storeUrl, isNull);
      expect(config.updateMessage?.en, 'Update');
      expect(config.maintenance, isTrue);
      expect(config.maintenanceMessage?.en, 'صيانة'); // empty → Arabic
      expect(config.features.adhkar, isFalse);
      expect(config.features.reminders, isTrue); // absent → on
      expect(config.salawatDailyGoal, 33);
      expect(config.preselectedIntentions, 1);
      expect(config.adhkarReminders['morning'], (hour: 5, minute: 15));
      expect(config.reminderSuggestions, [
        (categoryId: 'food', hour: 13, minute: 30),
      ]);
      expect(config.supportEmail, 'help@example.com');
    });

    test('an empty body gives the defaults', () {
      expect(AppConfigJson.parse({}), AppConfig.defaults);
    });

    test('malformed values keep their defaults', () {
      final config = AppConfigJson.parse({
        'maintenance': 'yes',
        'salawat': {'daily_goal': -5},
        'adhkar': {
          'reminder': {'morning': '25:00', 'evening': 7},
        },
        'reminders': {
          'suggestions': [
            {'category': 'food', 'time': 'noon'},
            'bad',
          ],
        },
        'contact': {'support_email': 'not an email'},
      });

      expect(config.maintenance, isFalse);
      expect(config.salawatDailyGoal, AppConfig.defaults.salawatDailyGoal);
      expect(config.adhkarReminders, AppConfig.defaults.adhkarReminders);
      expect(config.reminderSuggestions, isEmpty);
      expect(config.supportEmail, AppConfig.defaults.supportEmail);
    });

    test('a store link that is not a web link is dropped', () {
      final config = AppConfigJson.parse({
        'update': {
          'android': {'store_url': 'javascript:alert(1)'},
        },
      });
      expect(config.android.storeUrl, isNull);
    });
  });
}
