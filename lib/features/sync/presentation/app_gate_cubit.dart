import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/api_result.dart';
import '../domain/app_config.dart';
import '../domain/sync_repository.dart';

class AppGateState extends Equatable {
  const AppGateState({
    required this.config,
    this.update = const UpToDate(),
    this.offerUpdate = false,
    this.stringsRevision = 0,
  });

  /// The dashboard's settings in force now.
  final AppConfig config;
  final UpdateStatus update;

  /// Whether to offer the optional [update] (the user hasn't skipped it).
  final bool offerUpdate;

  /// Changes when new interface texts arrive, to load them again.
  final int stringsRevision;

  bool get blocked => config.maintenance || update is UpdateRequired;

  @override
  List<Object?> get props => [config, update, offerUpdate, stringsRevision];
}

/// The app-wide state the dashboard controls: settings, maintenance and
/// updates. It refreshes from the server at launch and on resume.
class AppGateCubit extends Cubit<AppGateState> {
  AppGateCubit(
    this._sync,
    this._device, {
    required AppVersion? appVersion,
    required String platform,
    DateTime Function()? clock,
  }) : _appVersion = appVersion,
       _platform = platform,
       _clock = clock ?? DateTime.now,
       super(AppGateState(config: _sync.config)) {
    _sub = _sync.configChanges.listen((_) => _publish());
    _publish();
  }

  final SyncRepository _sync;
  final DeviceRepository _device;
  final AppVersion? _appVersion;
  final String _platform;
  final DateTime Function() _clock;
  late final StreamSubscription<AppConfig> _sub;
  DateTime? _lastRefresh;

  /// Resuming the app more often than this does not ask the server again.
  static const refreshInterval = Duration(minutes: 10);

  /// Asks the server for newer settings, content and texts. Offline, the app
  /// keeps what it has.
  Future<void> refresh({bool force = false}) async {
    final now = _clock();
    final last = _lastRefresh;
    if (!force && last != null && now.difference(last) < refreshInterval) {
      return;
    }
    _lastRefresh = now;
    final result = await _sync.refresh();
    if (isClosed) return;
    if (result case Success(data: true)) _publish();
  }

  /// Registers this install with its language and reports finished days.
  Future<void> syncDevice(String languageCode) =>
      _device.sync(languageCode: languageCode);

  /// Interface texts for [languageCode] edited on the server.
  Map<String, String> textsFor(String languageCode) =>
      _sync.textsFor(languageCode);

  /// Counts an opened push notification (its `push_id`) for the stats.
  Future<void> recordPushOpened(String? pushId) =>
      _device.recordPushOpened(pushId);

  /// This install's id (shown in About for test notifications).
  Future<String> deviceId() => _device.deviceId();

  /// Hides the optional update until a newer one comes out.
  Future<void> skipUpdate() async {
    if (state.update case UpdateAvailable(:final version)) {
      await _sync.skipVersion(version);
    }
    if (!isClosed) _publish();
  }

  void _publish() {
    final config = _sync.config;
    final update = config.updateFor(platform: _platform, current: _appVersion);
    final skipped = _sync.skippedVersion;
    emit(
      AppGateState(
        config: config,
        update: update,
        offerUpdate: switch (update) {
          UpdateAvailable(:final version) =>
            skipped == null || skipped < version,
          _ => false,
        },
        stringsRevision: _sync.stringsRevision,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
