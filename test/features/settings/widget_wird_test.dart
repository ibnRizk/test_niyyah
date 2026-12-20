import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:niyyah/features/settings/presentation/widgets/home_widget_card.dart';

void main() {
  test('the widget always offers the wird of the hour', () {
    expect(widgetWirdAt(4), AdhkarPeriod.morning);
    expect(widgetWirdAt(11), AdhkarPeriod.morning);
    expect(widgetWirdAt(12), AdhkarPeriod.evening);
    expect(widgetWirdAt(20), AdhkarPeriod.evening);
    expect(widgetWirdAt(21), AdhkarPeriod.sleep);
    expect(widgetWirdAt(3), AdhkarPeriod.sleep);
  });
}
