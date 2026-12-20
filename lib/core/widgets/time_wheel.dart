import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import '../theme/theme_extensions.dart';

/// Inline time wheel, so picking a time needs no extra dialog.
class TimeWheel extends StatelessWidget {
  const TimeWheel({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CupertinoTheme(
        data: CupertinoThemeData(
          brightness: Theme.of(context).brightness,
          textTheme: CupertinoTextThemeData(
            dateTimePickerTextStyle: AppTextStyles.headline.copyWith(
              color: c.text,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        // Times read left to right in Arabic too ("8:30 ص").
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            initialDateTime: DateTime(
              now.year,
              now.month,
              now.day,
              hour,
              minute,
            ),
            use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
            itemExtent: 40,
            onDateTimeChanged: (d) => onChanged(d.hour, d.minute),
          ),
        ),
      ),
    );
  }
}
