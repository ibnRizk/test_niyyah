import 'package:equatable/equatable.dart';

import '../../intentions/domain/entities/intention.dart';

/// A `major.minor.patch` version; anything after `+` or `-` is ignored.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  /// `null` when [text] is not a version.
  static AppVersion? tryParse(String? text) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(text ?? '');
    if (match == null) return null;
    return AppVersion(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// The store versions of one platform.
class PlatformRelease extends Equatable {
  const PlatformRelease({this.minVersion, this.latestVersion, this.storeUrl});

  final AppVersion? minVersion;
  final AppVersion? latestVersion;
  final String? storeUrl;

  @override
  List<Object?> get props => [minVersion, latestVersion, storeUrl];
}

/// What the app should do about its version.
sealed class UpdateStatus extends Equatable {
  const UpdateStatus();

  @override
  List<Object?> get props => [];
}

final class UpToDate extends UpdateStatus {
  const UpToDate();
}

/// A newer version exists; the user may skip it.
final class UpdateAvailable extends UpdateStatus {
  const UpdateAvailable({required this.version, this.storeUrl});
  final AppVersion version;
  final String? storeUrl;

  @override
  List<Object?> get props => [version, storeUrl];
}

/// This version may no longer be used.
final class UpdateRequired extends UpdateStatus {
  const UpdateRequired({this.storeUrl});
  final String? storeUrl;

  @override
  List<Object?> get props => [storeUrl];
}

/// Parts of the app the admin can switch off.
class AppFeatures extends Equatable {
  const AppFeatures({
    this.adhkar = true,
    this.salawat = true,
    this.reminders = true,
    this.customIntentions = true,
    this.homeWidget = true,
  });

  final bool adhkar;
  final bool salawat;
  final bool reminders;
  final bool customIntentions;
  final bool homeWidget;

  @override
  List<Object?> get props => [
    adhkar,
    salawat,
    reminders,
    customIntentions,
    homeWidget,
  ];
}

/// A time of day, 24-hour.
typedef DayTime = ({int hour, int minute});

/// A one-tap reminder suggestion for an action.
typedef ReminderSuggestion = ({String categoryId, int hour, int minute});

/// Settings the dashboard controls (`GET /config`). [AppConfig.defaults] is
/// what the app does before it has ever reached the server.
class AppConfig extends Equatable {
  const AppConfig({
    this.android = const PlatformRelease(),
    this.ios = const PlatformRelease(),
    this.updateMessage,
    this.maintenance = false,
    this.maintenanceMessage,
    this.features = const AppFeatures(),
    this.salawatDailyGoal = 100,
    this.preselectedIntentions = 3,
    this.adhkarReminders = const {
      'morning': (hour: 6, minute: 0),
      'evening': (hour: 17, minute: 0),
      'sleep': (hour: 22, minute: 30),
    },
    this.reminderSuggestions = const [
      (categoryId: 'day', hour: 5, minute: 30),
      (categoryId: 'work', hour: 8, minute: 30),
      (categoryId: 'food', hour: 14, minute: 0),
      (categoryId: 'study', hour: 16, minute: 0),
      (categoryId: 'sleep', hour: 23, minute: 0),
    ],
    this.supportEmail = 'support@niyyah.app',
  });

  static const defaults = AppConfig();

  final PlatformRelease android;
  final PlatformRelease ios;
  final LocalizedText? updateMessage;
  final bool maintenance;
  final LocalizedText? maintenanceMessage;
  final AppFeatures features;
  final int salawatDailyGoal;
  final int preselectedIntentions;

  /// Default reminder time per adhkar period name.
  final Map<String, DayTime> adhkarReminders;
  final List<ReminderSuggestion> reminderSuggestions;
  final String supportEmail;

  /// What [current] on [platform] (`android` or `ios`) should do.
  UpdateStatus updateFor({
    required String platform,
    required AppVersion? current,
  }) {
    final release = switch (platform) {
      'android' => android,
      'ios' => ios,
      _ => null,
    };
    if (release == null || current == null) return const UpToDate();
    final min = release.minVersion;
    if (min != null && current < min) {
      return UpdateRequired(storeUrl: release.storeUrl);
    }
    final latest = release.latestVersion;
    if (latest != null && current < latest) {
      return UpdateAvailable(version: latest, storeUrl: release.storeUrl);
    }
    return const UpToDate();
  }

  @override
  List<Object?> get props => [
    android,
    ios,
    updateMessage,
    maintenance,
    maintenanceMessage,
    features,
    salawatDailyGoal,
    preselectedIntentions,
    adhkarReminders,
    reminderSuggestions,
    supportEmail,
  ];
}
