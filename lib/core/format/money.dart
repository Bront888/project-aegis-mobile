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
