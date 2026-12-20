import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/router/app_router.dart';

void main() {
  test('a widget link opens home instead of "page not found"', () {
    expect(
      widgetLinkRedirect(
        Uri.parse('niyyah://intention/salawat'),
        onboardingDone: true,
      ),
      AppRoutes.home,
    );
  });

  test('a widget link before onboarding stays on onboarding', () {
    expect(
      widgetLinkRedirect(
        Uri.parse('niyyah://adhkar/morning'),
        onboardingDone: false,
      ),
      AppRoutes.onboarding,
    );
  });

  test('app paths are left alone', () {
    expect(
      widgetLinkRedirect(Uri.parse('/intention/work'), onboardingDone: true),
      isNull,
    );
  });
}
