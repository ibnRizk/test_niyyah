import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/adhkar.dart';

/// How each wird looks and is named, in one place.
extension WirdStyle on AdhkarPeriod {
  String get titleKey => switch (this) {
    AdhkarPeriod.morning => 'wird_morning',
    AdhkarPeriod.evening => 'wird_evening',
    AdhkarPeriod.sleep => 'wird_sleep',
  };

  /// When it is said, under the title.
  String get timeKey => switch (this) {
    AdhkarPeriod.morning => 'adhkar_morning_time',
    AdhkarPeriod.evening => 'adhkar_evening_time',
    AdhkarPeriod.sleep => 'adhkar_sleep_time',
  };

  String get notifyKey => switch (this) {
    AdhkarPeriod.morning => 'adhkar_notify_morning',
    AdhkarPeriod.evening => 'adhkar_notify_evening',
    AdhkarPeriod.sleep => 'adhkar_notify_sleep',
  };

  /// Under "استحضر نيتك قبل الورد".
  String get intentionBodyKey => switch (this) {
    AdhkarPeriod.sleep => 'wird_intention_body_sleep',
    _ => 'wird_intention_body',
  };

  IconData get icon => switch (this) {
    AdhkarPeriod.morning => Icons.wb_sunny_rounded,
    AdhkarPeriod.evening => Icons.nights_stay_rounded,
    AdhkarPeriod.sleep => Icons.bed_rounded,
  };

  /// A key of `CategoryTones`.
  String get tone => switch (this) {
    AdhkarPeriod.morning => 'amber',
    AdhkarPeriod.evening => 'indigo',
    AdhkarPeriod.sleep => 'plum',
  };

  List<Color> get heroColors => switch (this) {
    AdhkarPeriod.morning => const [BrandColors.emerald, Color(0xFF084638)],
    AdhkarPeriod.evening => const [Color(0xFF13283A), BrandColors.night],
    AdhkarPeriod.sleep => const [Color(0xFF2A1C38), Color(0xFF0E1020)],
  };
}
