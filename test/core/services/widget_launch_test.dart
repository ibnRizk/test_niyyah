import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/services/home_widget_service.dart';

void main() {
  test('reads an action launch', () {
    final launch = WidgetLaunch.parse(Uri.parse('niyyah://intention/work'));
    expect((launch as IntentionLaunch).categoryId, 'work');
  });

  test('reads a wird launch', () {
    final launch = WidgetLaunch.parse(Uri.parse('niyyah://adhkar/evening'));
    expect((launch as WirdLaunch).period, 'evening');
  });

  test('ignores unknown or empty links', () {
    expect(WidgetLaunch.parse(Uri.parse('niyyah://other/x')), isNull);
    expect(WidgetLaunch.parse(Uri.parse('niyyah://adhkar')), isNull);
  });
}
