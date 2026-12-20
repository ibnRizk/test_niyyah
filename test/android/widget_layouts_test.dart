import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Views a home screen widget may use: anything else (a plain `View`, for
/// one) makes the launcher show "Couldn't add widget".
/// https://developer.android.com/develop/ui/views/appwidgets/layouts
const _allowed = {
  'FrameLayout',
  'LinearLayout',
  'RelativeLayout',
  'GridLayout',
  'AnalogClock',
  'Button',
  'Chronometer',
  'ImageButton',
  'ImageView',
  'ProgressBar',
  'TextView',
  'ViewFlipper',
  'ListView',
  'GridView',
  'StackView',
  'AdapterViewFlipper',
  'CheckBox',
  'Switch',
  'RadioButton',
  'RadioGroup',
  'TextClock',
  'ViewStub',
};

void main() {
  final infos = Directory(
    'android/app/src/main/res/xml',
  ).listSync().whereType<File>().where((f) => f.path.endsWith('_info.xml'));

  final layouts = {
    for (final info in infos)
      ...RegExp(
        r'@layout/(\w+)',
      ).allMatches(info.readAsStringSync()).map((m) => m.group(1)!),
  };

  test('finds the widget layouts', () {
    expect(
      layouts,
      containsAll(['niyyah_widget_layout', 'salawat_widget_layout']),
    );
  });

  for (final name in layouts) {
    test('$name uses only views a home screen widget allows', () {
      final xml = File(
        'android/app/src/main/res/layout/$name.xml',
      ).readAsStringSync();
      final tags = RegExp(
        r'<([A-Za-z][\w.]*)',
      ).allMatches(xml).map((m) => m.group(1)!).toSet();
      expect(tags.difference(_allowed), isEmpty);
    });
  }
}
