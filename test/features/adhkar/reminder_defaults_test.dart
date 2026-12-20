import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/adhkar/data/adhkar_data_sources.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  var defaultHour = 6;

  AdhkarReminderStore store() => AdhkarReminderStore(
    prefs,
    defaults: (p) =>
        AdhkarReminder.defaults(p).copyWith(hour: defaultHour, minute: 0),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    defaultHour = 6;
  });

  test('a time the user never picked follows a new default', () async {
    final first = store().read(AdhkarPeriod.morning);
    // The app saves texts at every launch.
    await store().write(first.copyWith(title: 'أذكار الصباح'));

    defaultHour = 5;
    final next = store().read(AdhkarPeriod.morning);

    expect(next.hour, 5);
    expect(next.title, 'أذكار الصباح');
  });

  test('a time the user picked is kept', () async {
    await store().write(
      AdhkarReminder.defaults(AdhkarPeriod.morning).copyWith(hour: 7),
      byUser: true,
    );
    // Later launches save texts without byUser.
    await store().write(
      store().read(AdhkarPeriod.morning).copyWith(title: 'x'),
    );

    defaultHour = 5;
    expect(store().read(AdhkarPeriod.morning).hour, 7);
  });

  test('settings saved by older versions keep their time', () async {
    await prefs.setString(
      'adhkar_reminder_morning',
      jsonEncode({'enabled': true, 'hour': 8, 'minute': 15}),
    );
    defaultHour = 5;
    expect(store().read(AdhkarPeriod.morning).hour, 8);
  });
}
