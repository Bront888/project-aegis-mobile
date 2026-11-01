import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/format/money.dart';

void main() {
  _parsingTests();

  test('formats kobo as naira with separators', () {
    expect(formatNaira(0), '₦0');
    expect(formatNaira(99), '₦0.99');
    expect(formatNaira(100), '₦1');
    expect(formatNaira(123450), '₦1,234.50');
    expect(formatNaira(500000), '₦5,000');
    expect(formatNaira(123456789), '₦1,234,567.89');
    expect(formatNaira(-250050), '-₦2,500.50');
  });
}

void _parsingTests() {
  group('parseNairaToKobo', () {
    test('reads whole naira', () {
      expect(parseNairaToKobo('1200'), 120000);
      expect(parseNairaToKobo('0'), 0);
    });

    test('reads kobo without floating point error', () {
      expect(parseNairaToKobo('19.99'), 1999);
      expect(parseNairaToKobo('199.90'), 19990);
      expect(parseNairaToKobo('0.01'), 1);
      expect(parseNairaToKobo('1.1'), 110);
    });

    test('ignores the naira sign, commas and spaces', () {
      expect(parseNairaToKobo(' ₦1,234.50 '), 123450);
    });

    test('refuses anything that is not a clean amount', () {
      expect(parseNairaToKobo(''), isNull);
      expect(parseNairaToKobo('abc'), isNull);
      expect(parseNairaToKobo('1.234'), isNull);
      expect(parseNairaToKobo('1.2.3'), isNull);
      expect(parseNairaToKobo('1e3'), isNull);
      expect(parseNairaToKobo('--5'), isNull);
      expect(parseNairaToKobo('999999999'), isNull);
    });

    test('round trips through formatNaira', () {
      for (final kobo in [0, 1, 99, 100, 19990, 123450, 500000]) {
        expect(parseNairaToKobo(formatNaira(kobo)), kobo);
      }
    });
  });
}
