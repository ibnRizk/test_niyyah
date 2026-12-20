import 'package:equatable/equatable.dart';

import '../../../core/error/api_result.dart';
import '../../intentions/domain/entities/intention.dart';

/// Actions of `intentions.json` whose intentions are called up before a wird.
const dhikrCategoryId = 'dhikr';
const sleepCategoryId = 'sleep';

enum AdhkarPeriod {
  morning,
  evening,
  sleep;

  /// The intentions called up before this wird: the bedtime adhkar go with
  /// the intentions of sleep, the others with those of dhikr.
  String get intentionCategoryId => switch (this) {
    AdhkarPeriod.sleep => sleepCategoryId,
    _ => dhikrCategoryId,
  };

  /// The wirds that go with the intentions of [categoryId].
  static List<AdhkarPeriod> forCategory(String categoryId) => [
    for (final p in values)
      if (p.intentionCategoryId == categoryId) p,
  ];

  static AdhkarPeriod? tryParse(String? value) =>
      values.where((p) => p.name == value).firstOrNull;

  /// The wird that suits [time]: morning until noon, evening from Asr,
  /// and the sleep adhkar late at night.
  static AdhkarPeriod? suggestedAt(DateTime time) => switch (time.hour) {
    >= 4 && < 12 => morning,
    >= 15 && < 21 => evening,
    >= 21 || < 4 => sleep,
    _ => null,
  };
}

/// One remembrance and how many times to say it.
class Dhikr extends Equatable {
  const Dhikr({
    required this.id,
    required this.text,
    required this.count,
    required this.source,
    this.virtue,
    this.isQuran = false,
  });

  final String id;

  /// Always Arabic: adhkar are said in their original words.
  final String text;
  final int count;
  final LocalizedText source;
  final LocalizedText? virtue;
  final bool isQuran;

  @override
  List<Object?> get props => [id, count];
}

/// Today's counts for one wird.
class WirdProgress extends Equatable {
  const WirdProgress({required this.period, this.counts = const {}});

  final AdhkarPeriod period;
  final Map<String, int> counts;

  int countOf(String dhikrId) => counts[dhikrId] ?? 0;

  bool isDone(Dhikr d) => countOf(d.id) >= d.count;

  int doneCount(List<Dhikr> adhkar) => adhkar.where(isDone).length;

  bool isComplete(List<Dhikr> adhkar) =>
      adhkar.isNotEmpty && adhkar.every(isDone);

  /// Share of the adhkar finished, 0–1.
  double fraction(List<Dhikr> adhkar) =>
      adhkar.isEmpty ? 0 : doneCount(adhkar) / adhkar.length;

  WirdProgress withCount(String dhikrId, int count) =>
      WirdProgress(period: period, counts: {...counts, dhikrId: count});

  @override
  List<Object?> get props => [period, counts];
}

/// How far one wird got today, for the home buttons.
class WirdSummary extends Equatable {
  const WirdSummary({
    required this.period,
    required this.done,
    required this.total,
  });

  final AdhkarPeriod period;
  final int done;
  final int total;

  bool get complete => total > 0 && done >= total;
  double get fraction => total == 0 ? 0 : done / total;

  @override
  List<Object?> get props => [period, done, total];
}

/// The daily notification for one wird.
class AdhkarReminder extends Equatable {
  const AdhkarReminder({
    required this.period,
    required this.enabled,
    required this.hour,
    required this.minute,
    this.title = '',
    this.body = '',
  });

  /// After Fajr, after Asr, and at bedtime; on until the user turns them off.
  factory AdhkarReminder.defaults(AdhkarPeriod period) => switch (period) {
    AdhkarPeriod.morning => const AdhkarReminder(
      period: AdhkarPeriod.morning,
      enabled: true,
      hour: 6,
      minute: 0,
    ),
    AdhkarPeriod.evening => const AdhkarReminder(
      period: AdhkarPeriod.evening,
      enabled: true,
      hour: 17,
      minute: 0,
    ),
    AdhkarPeriod.sleep => const AdhkarReminder(
      period: AdhkarPeriod.sleep,
      enabled: true,
      hour: 22,
      minute: 30,
    ),
  };

  final AdhkarPeriod period;
  final bool enabled;
  final int hour;
  final int minute;

  /// Localized by the caller when saving, so it can be rescheduled later.
  final String title;
  final String body;

  AdhkarReminder copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    String? title,
    String? body,
  }) => AdhkarReminder(
    period: period,
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    title: title ?? this.title,
    body: body ?? this.body,
  );

  @override
  List<Object?> get props => [period, enabled, hour, minute, title, body];
}

/// Shows the adhkar reminders (implemented by the data layer).
abstract interface class AdhkarReminderScheduler {
  Future<bool> ensurePermission();
  Future<void> schedule(AdhkarReminder reminder);
  Future<void> cancel(AdhkarPeriod period);
}

abstract interface class AdhkarRepository {
  Future<ApiResult<List<Dhikr>>> getAdhkar(AdhkarPeriod period);

  /// Counts for today; a new day starts from zero.
  Future<ApiResult<WirdProgress>> getProgress(AdhkarPeriod period);

  Future<ApiResult<void>> saveCount(
    AdhkarPeriod period,
    String dhikrId,
    int count,
  );

  Future<ApiResult<void>> resetProgress(AdhkarPeriod period);

  /// Today's progress of both wirds.
  Future<ApiResult<List<WirdSummary>>> getSummaries();

  /// Emits when progress changes, so the home buttons refresh.
  Stream<void> get changes;

  Future<ApiResult<AdhkarReminder>> getReminder(AdhkarPeriod period);

  /// Stores [reminder] and schedules or cancels its notification.
  Future<ApiResult<AdhkarReminder>> saveReminder(AdhkarReminder reminder);

  Future<bool> ensurePermission();

  /// Schedules the enabled reminders again (e.g. at start-up).
  Future<void> rescheduleReminders();

  /// Stores the notification texts in the current language and schedules
  /// every enabled reminder, the default ones included.
  Future<void> applyReminderTexts({
    required Map<AdhkarPeriod, String> titles,
    required String body,
  });

  /// Asks for the notification permission the first time only.
  Future<void> requestPermissionOnce();

  /// Whether the intentions were called up before [period]'s wird today.
  Future<bool> isIntendedToday(AdhkarPeriod period);

  Future<ApiResult<void>> markIntendedToday(AdhkarPeriod period);
}
