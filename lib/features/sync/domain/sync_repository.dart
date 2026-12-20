import '../../../core/error/api_result.dart';
import 'app_config.dart';

/// Keeps the app's copy of what the dashboard controls: settings, content
/// and texts. Everything works offline from the last copy, or from what is
/// bundled with the app.
abstract interface class SyncRepository {
  /// The settings in force now (the last ones received, else the defaults).
  AppConfig get config;

  /// Emits the settings whenever new ones arrive.
  Stream<AppConfig> get configChanges;

  /// Emits whenever new content (actions, intentions, adhkar) arrives.
  Stream<void> get contentChanges;

  /// Increases whenever new interface texts arrive.
  int get stringsRevision;

  /// Interface texts for [languageCode] edited on the server.
  Map<String, String> textsFor(String languageCode);

  /// Asks the server for newer settings, content and texts. Succeeds with
  /// `true` when anything changed. Without a connection it fails and the
  /// app keeps what it has.
  Future<ApiResult<bool>> refresh();

  /// The newest version the user chose to skip, if any.
  AppVersion? get skippedVersion;
  Future<void> skipVersion(AppVersion version);
}

/// This install, as the server knows it.
abstract interface class DeviceRepository {
  /// The random id of this install (shown in About for test pushes).
  Future<String> deviceId();

  /// Registers or refreshes this install, then reports finished days.
  Future<ApiResult<void>> sync({required String languageCode});

  /// Notes that the push notification [pushId] was opened today.
  Future<void> recordPushOpened(String? pushId);
}
