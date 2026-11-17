import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/greeting.dart';

void main() {
  test('greeting follows the time of day', () {
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 0, 0)), 'Good morning');
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 11, 59)), 'Good morning');
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 12, 0)), 'Good afternoon');
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 16, 59)), 'Good afternoon');
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 17, 0)), 'Good evening');
    expect(timeOfDayGreeting(DateTime(2026, 11, 17, 23, 59)), 'Good evening');
  });
}
