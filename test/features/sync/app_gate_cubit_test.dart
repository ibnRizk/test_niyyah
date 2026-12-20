import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/features/sync/domain/app_config.dart';
import 'package:niyyah/features/sync/domain/sync_repository.dart';
import 'package:niyyah/features/sync/presentation/app_gate_cubit.dart';

class _Sync implements SyncRepository {
  _Sync(this.config);

  @override
  AppConfig config;
  final _changes = StreamController<AppConfig>.broadcast();
  int refreshes = 0;

  @override
  AppVersion? skippedVersion;

  void push(AppConfig next) {
    config = next;
    _changes.add(next);
  }

  @override
  Stream<AppConfig> get configChanges => _changes.stream;

  @override
  Stream<void> get contentChanges => const Stream.empty();

  @override
  int get stringsRevision => 0;

  @override
  Map<String, String> textsFor(String languageCode) => const {};

  @override
  Future<ApiResult<bool>> refresh() async {
    refreshes++;
    return const Success(false);
  }

  @override
  Future<void> skipVersion(AppVersion version) async =>
      skippedVersion = version;
}

class _Device implements DeviceRepository {
  @override
  Future<String> deviceId() async => 'id';

  @override
  Future<void> recordPushOpened(String? pushId) async {}

  @override
  Future<ApiResult<void>> sync({required String languageCode}) async =>
      const Success(null);
}

final _withUpdate = AppConfig(
  android: PlatformRelease(
    minVersion: AppVersion.tryParse('1.0.0'),
    latestVersion: AppVersion.tryParse('1.2.0'),
  ),
);

void main() {
  var now = DateTime(2026, 12, 20, 10);

  AppGateCubit gate(_Sync sync) => AppGateCubit(
    sync,
    _Device(),
    appVersion: const AppVersion(1, 1, 0),
    platform: 'android',
    clock: () => now,
  );

  setUp(() => now = DateTime(2026, 12, 20, 10));

  test('starts from the settings the app already has', () async {
    final cubit = gate(_Sync(const AppConfig(maintenance: true)));
    expect(cubit.state.blocked, isTrue);
    await cubit.close();
  });

  test('offers a newer version until the user skips it', () async {
    final sync = _Sync(_withUpdate);
    final cubit = gate(sync);
    expect(cubit.state.offerUpdate, isTrue);

    await cubit.skipUpdate();

    expect(cubit.state.offerUpdate, isFalse);
    expect(gate(sync).state.offerUpdate, isFalse);
    await cubit.close();
  });

  test('offers again when an even newer version comes out', () async {
    final sync = _Sync(_withUpdate)
      ..skippedVersion = AppVersion.tryParse('1.2.0');
    final cubit = gate(sync);

    sync.push(
      AppConfig(
        android: PlatformRelease(latestVersion: AppVersion.tryParse('1.3.0')),
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.offerUpdate, isTrue);
    await cubit.close();
  });

  test('maintenance from the server blocks the app at once', () async {
    final sync = _Sync(AppConfig.defaults);
    final cubit = gate(sync);

    sync.push(const AppConfig(maintenance: true));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.blocked, isTrue);
    await cubit.close();
  });

  test('resuming soon after a refresh does not ask the server again', () async {
    final sync = _Sync(AppConfig.defaults);
    final cubit = gate(sync);

    await cubit.refresh(force: true);
    now = now.add(const Duration(minutes: 2));
    await cubit.refresh();
    expect(sync.refreshes, 1);

    now = now.add(AppGateCubit.refreshInterval);
    await cubit.refresh();
    expect(sync.refreshes, 2);
    await cubit.close();
  });
}
