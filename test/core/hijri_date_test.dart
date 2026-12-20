import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/utils/hijri_date.dart';

void main() {
  test('converts a known date (1 Ramadan 1445 ≈ 11 Mar 2024)', () {
    final h = HijriDate.fromGregorian(DateTime(2024, 3, 11));
    expect(h.year, 1445);
    expect(h.month, 9);
    // The tabular calendar may differ from the sighted one by a day.
    expect(h.day, inInclusiveRange(1, 2));
  });

  test('converts 17 Dec 2026 to Rajab 1448', () {
    final h = HijriDate.fromGregorian(DateTime(2026, 12, 17));
    expect(h.year, 1448);
    expect(h.monthName('ar'), 'رجب');
    expect(h.monthName('en'), 'Rajab');
  });
}
