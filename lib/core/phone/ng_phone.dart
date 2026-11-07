/// Nigerian mobile numbers in E.164 form (`+234803...`), the only shape the
/// backend accepts for phone sign-in (contract update #9, A).
class NgPhone {
  const NgPhone._();

  /// Returns the E.164 number for [input], or null when it is not a Nigerian
  /// mobile number. Accepts `0803 123 4567`, `803 123 4567`, `2348031234567`
  /// and `+234 803 123 4567`, with spaces, dots, dashes or brackets.
  static String? normalize(String input) {
    final cleaned = input.trim().replaceAll(RegExp(r'[\s().\-]'), '');
    if (cleaned.isEmpty) return null;

    var digits = cleaned;
    if (digits.startsWith('+')) digits = digits.substring(1);
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;

    String national;
    if (digits.startsWith('234')) {
      national = digits.substring(3);
      // People sometimes type +234 0803...: drop that extra trunk zero.
      if (national.length == 11 && national.startsWith('0')) {
        national = national.substring(1);
      }
    } else if (digits.startsWith('0')) {
      national = digits.substring(1);
    } else {
      national = digits;
    }

    // Mobile numbers are 10 digits after the country code and start with
    // 7, 8 or 9 (070, 080, 081, 090, 091...). Landlines would never get SMS.
    if (!RegExp(r'^[789]\d{9}$').hasMatch(national)) return null;
    return '+234$national';
  }

  /// A number safe to show or log: only the last three digits remain.
  static String mask(String e164) {
    if (e164.length <= 3) return '•' * e164.length;
    final hidden = e164.length - 3;
    return '+234${'•' * (hidden - 4).clamp(0, 99)}${e164.substring(e164.length - 3)}';
  }
}
