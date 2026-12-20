const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// Formats [value] with Arabic-Indic digits when [languageCode] is `ar`.
String localizedNumber(num value, String languageCode, {int decimals = 0}) {
  final text = decimals > 0
      ? value.toStringAsFixed(decimals)
      : value.round().toString();
  if (languageCode != 'ar') return text;
  final buffer = StringBuffer();
  for (final char in text.split('')) {
    final digit = int.tryParse(char);
    if (digit != null) {
      buffer.write(_arabicDigits[digit]);
    } else if (char == '.') {
      buffer.write('٫');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// Replaces the Western digits inside [text] when [languageCode] is `ar`.
String localizeDigits(String text, String languageCode) {
  if (languageCode != 'ar') return text;
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => _arabicDigits[int.parse(m[0]!)],
  );
}
