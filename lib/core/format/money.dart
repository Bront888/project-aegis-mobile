/// Formats an amount in kobo (100 kobo = 1 naira) for display, for example
/// `123450` becomes `₦1,234.50` and `500000` becomes `₦5,000`.
String formatNaira(int kobo) {
  final negative = kobo < 0;
  final absolute = kobo.abs();
  final naira = absolute ~/ 100;
  final cents = absolute % 100;

  final digits = naira.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }

  final fraction = cents == 0 ? '' : '.${cents.toString().padLeft(2, '0')}';
  return '${negative ? '-' : ''}₦$buffer$fraction';
}

/// Reads a typed naira amount such as `1200`, `1,200.50` or `₦99.9` into whole
/// kobo. Returns null when the text is not a clean amount.
///
/// Deliberately avoids `double`: parsing money as a floating point number can
/// turn 19.99 into 1998 kobo.
int? parseNairaToKobo(String input) {
  var text = input.trim().replaceAll('₦', '').replaceAll(',', '').replaceAll(' ', '');
  if (text.isEmpty) return null;

  var negative = false;
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1);
  }

  final parts = text.split('.');
  if (parts.length > 2) return null;

  final whole = parts[0].isEmpty ? '0' : parts[0];
  if (!_isDigits(whole)) return null;

  var fraction = parts.length == 2 ? parts[1] : '';
  if (fraction.length > 2) return null;
  if (fraction.isNotEmpty && !_isDigits(fraction)) return null;
  fraction = fraction.padRight(2, '0');

  final naira = int.tryParse(whole);
  final kobo = int.tryParse(fraction.isEmpty ? '0' : fraction);
  if (naira == null || kobo == null) return null;

  // Guard against an amount so large it would overflow on the server.
  if (naira > 99999999) return null;

  final total = naira * 100 + kobo;
  return negative ? -total : total;
}

bool _isDigits(String text) {
  if (text.isEmpty) return false;
  for (final unit in text.codeUnits) {
    if (unit < 0x30 || unit > 0x39) return false;
  }
  return true;
}
