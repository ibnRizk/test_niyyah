/// Midnight of [date] in local time, used as a day key.
DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Day of the year, 1-based.
int dayOfYear(DateTime date) =>
    dayOf(date).difference(DateTime(date.year)).inDays + 1;

/// [date]'s local day as `yyyy-MM-dd`, the key the app stores days under.
String dayKey(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-'
      '${two(date.day)}';
}
