import 'dart:async';

import '../../../core/error/api_result.dart';
import '../../../core/utils/log.dart';
import '../domain/adhkar.dart';
import 'adhkar_data_sources.dart';

class AdhkarRepositoryImpl implements AdhkarRepository {
  AdhkarRepositoryImpl({
    required AdhkarAssetDataSource adhkar,
    required AdhkarProgressDataSource progress,
    required AdhkarReminderStore reminders,
    required AdhkarReminderScheduler scheduler,
    DateTime Function()? clock,
  }) : _adhkar = adhkar,
       _progress = progress,
       _reminders = reminders,
       _scheduler = scheduler,
       _clock = clock ?? DateTime.now {
    // New adhkar from the server redraw what shows them.
    _adhkar.changes.listen((_) => _changes.add(null));
  }

  final AdhkarAssetDataSource _adhkar;
  final AdhkarProgressDataSource _progress;
  final AdhkarReminderStore _reminders;
  final AdhkarReminderScheduler _scheduler;
  final DateTime Function() _clock;
  final _changes = StreamController<void>.broadcast();

  /// The local calendar day, `yyyy-MM-dd`.
  String get _today {
    final d = _clock();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<ApiResult<List<Dhikr>>> getAdhkar(AdhkarPeriod period) =>
      guard(() => _adhkar.load(period));

  @override
  Future<ApiResult<WirdProgress>> getProgress(AdhkarPeriod period) => guard(
    () async => WirdProgress(
      period: period,
      counts: await _progress.counts(_today, period),
    ),
  );

  @override
  Future<ApiResult<void>> saveCount(
    AdhkarPeriod period,
    String dhikrId,
    int count,
  ) => guard(() async {
    await _progress.save(_today, period, dhikrId, count < 0 ? 0 : count);
    _changes.add(null);
  });

  @override
  Future<ApiResult<void>> resetProgress(AdhkarPeriod period) => guard(() async {
    await _progress.clear(_today, period);
    _changes.add(null);
  });

  @override
  Future<ApiResult<List<WirdSummary>>> getSummaries() => guard(() async {
    final day = _today;
    final summaries = <WirdSummary>[];
    for (final period in AdhkarPeriod.values) {
      final adhkar = await _adhkar.load(period);
      final progress = WirdProgress(
        period: period,
        counts: await _progress.counts(day, period),
      );
      summaries.add(
        WirdSummary(
          period: period,
          done: progress.doneCount(adhkar),
          total: adhkar.length,
        ),
      );
    }
    return summaries;
  });

  @override
  Future<ApiResult<AdhkarReminder>> getReminder(AdhkarPeriod period) =>
      guard(() async => _reminders.read(period));

  @override
  Future<ApiResult<AdhkarReminder>> saveReminder(AdhkarReminder reminder) =>
      guard(() async {
        await _reminders.write(reminder, byUser: true);
        await _sync(reminder);
        return reminder;
      });

  @override
  Future<bool> ensurePermission() async {
    try {
      return await _scheduler.ensurePermission();
    } catch (e) {
      Log.w('Permission request failed: $e');
      return false;
    }
  }

  @override
  Future<void> rescheduleReminders() async {
    for (final period in AdhkarPeriod.values) {
      final r = _reminders.read(period);
      // Texts come from the UI on start; until then there is nothing to show.
      if (r.enabled && r.title.isNotEmpty) await _sync(r);
    }
  }

  @override
  Future<void> applyReminderTexts({
    required Map<AdhkarPeriod, String> titles,
    required String body,
  }) async {
    for (final period in AdhkarPeriod.values) {
      final stored = _reminders.read(period);
      final r = stored.copyWith(title: titles[period], body: body);
      try {
        if (r != stored) await _reminders.write(r);
      } catch (e) {
        Log.w('Adhkar reminder texts not saved: $e');
      }
      if (r.enabled) await _sync(r);
    }
  }

  @override
  Future<void> requestPermissionOnce() async {
    if (_reminders.permissionAsked) return;
    await _reminders.markPermissionAsked();
    await ensurePermission();
  }

  @override
  Future<bool> isIntendedToday(AdhkarPeriod period) async =>
      _reminders.intendedDay(period) == _today;

  @override
  Future<ApiResult<void>> markIntendedToday(AdhkarPeriod period) =>
      guard(() => _reminders.saveIntendedDay(period, _today));

  /// A scheduling failure keeps the saved settings.
  Future<void> _sync(AdhkarReminder r) async {
    try {
      if (r.enabled && r.title.isNotEmpty) {
        await _scheduler.schedule(r);
      } else {
        await _scheduler.cancel(r.period);
      }
    } catch (e) {
      Log.w('Adhkar reminder ${r.period.name} not scheduled: $e');
    }
  }
}
