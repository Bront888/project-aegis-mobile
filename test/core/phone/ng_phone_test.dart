import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/phone/ng_phone.dart';

void main() {
  group('normalize', () {
    test('turns every common way of writing a number into E.164', () {
      for (final input in [
        '08031234567',
        '0803 123 4567',
        '803-123-4567',
        '8031234567',
        '2348031234567',
        '+234 803 123 4567',
        '+234 (0) 803 123 4567',
        '  +2348031234567  ',
        '(0803) 123.4567',
      ]) {
        expect(NgPhone.normalize(input), '+2348031234567', reason: input);
      }
    });

    test('accepts the 07x, 08x and 09x mobile ranges', () {
      expect(NgPhone.normalize('07012345678'), '+2347012345678');
      expect(NgPhone.normalize('09012345678'), '+2349012345678');
      expect(NgPhone.normalize('08123456789'), '+2348123456789');
    });

    test('rejects what is not a Nigerian mobile number', () {
      for (final input in [
        '',
        '   ',
        'abc',
        '0803123456', // too short
        '080312345678', // too long
        '01234567890', // landline range
        '+14155552671', // other country
        '+234803123456a',
        '0803 123 4567 ext 2',
        '+2348031234567 8',
      ]) {
        expect(NgPhone.normalize(input), isNull, reason: input);
      }
    });
  });

  group('mask', () {
    test('shows only the last three digits', () {
      final masked = NgPhone.mask('+2348031234567');
      expect(masked.endsWith('567'), isTrue);
      expect(masked.contains('8031234'), isFalse);
      expect(masked.length, '+2348031234567'.length);
    });
  });
}
