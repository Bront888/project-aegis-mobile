import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/format/money.dart';

void main() {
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
