import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/exceptions.dart';
import '../domain/salawat.dart';

/// Keeps today's count and the lifetime total; a new day starts at zero.
///
/// The Android salawat widget counts into the same preferences, so they are
/// reloaded before each read and the widget is redrawn after each change.
class SalawatRepositoryImpl implements SalawatRepository {
  SalawatRepositoryImpl(
    this._prefs, {
    Future<void> Function()? onChanged,
    int Function()? dailyGoal,
    DateTime Function()? clock,
  }) : _onChanged = onChanged,
       _dailyGoal = dailyGoal,
       _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  final Future<void> Function()? _onChanged;
  final int Function()? _dailyGoal;
  final DateTime Function() _clock;

  static const _dayKey = 'salawat_day';
  static const _todayKey = 'salawat_today';
  static const _totalKey = 'salawat_total';

  String get _day {
    final d = _clock();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  SalawatCount _read() => SalawatCount(
    today: _prefs.getString(_dayKey) == _day
        ? _prefs.getInt(_todayKey) ?? 0
        : 0,
    total: _prefs.getInt(_totalKey) ?? 0,
    goal: _dailyGoal?.call() ?? SalawatCount.defaultGoal,
  );

  @override
  Future<ApiResult<SalawatCount>> getCount() => guard(() async {
    await _prefs.reload();
    return _read();
  });

  @override
  Future<ApiResult<SalawatCount>> add(int times) => guard(() async {
    await _prefs.reload();
    final current = _read();
    final next = current.copyWith(
      today: current.today + times,
      total: current.total + times,
    );
    final ok = await Future.wait([
      _prefs.setString(_dayKey, _day),
      _prefs.setInt(_todayKey, next.today),
      _prefs.setInt(_totalKey, next.total),
    ]);
    if (ok.contains(false)) throw const CacheException('Salawat not saved');
    unawaited(_onChanged?.call());
    return next;
  });
}
