import 'package:dutylink/features/auth/countries.dart';
import 'package:dutylink/features/auth/phone_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

void main() {
  group('toE164', () {
    test('reads a Rwandan national number with leading zero', () {
      expect(toE164('0788 000 001', country: IsoCode.RW), '+250788000001');
    });

    test('reads a number without the leading zero', () {
      expect(toE164('788000001', country: IsoCode.RW), '+250788000001');
    });

    test('keeps an international number, whatever country is selected', () {
      expect(toE164('+250 788 000 002', country: IsoCode.KE), '+250788000002');
    });

    test('uses the selected country for national numbers', () {
      expect(toE164('0712 345 678', country: IsoCode.KE), '+254712345678');
    });

    test('rejects empty, too short and non-numeric input', () {
      expect(toE164('', country: IsoCode.RW), isNull);
      expect(toE164('123', country: IsoCode.RW), isNull);
      expect(toE164('hello', country: IsoCode.RW), isNull);
    });
  });

  group('normalizeContactNumbers', () {
    test(
      'keeps valid numbers, drops duplicates, invalid ones and own number',
      () {
        final result = normalizeContactNumbers(
          [
            '0788000002',
            '+250 788 000 002', // same number, different format
            '+250788000003',
            '12',
            'Mama',
            '+250788000001', // own number
          ],
          defaultCountry: IsoCode.RW,
          ownE164: '+250788000001',
        );
        expect(result, ['+250788000002', '+250788000003']);
      },
    );

    test('returns an empty list when nothing is valid', () {
      expect(
        normalizeContactNumbers(['abc', ''], defaultCountry: IsoCode.RW),
        isEmpty,
      );
    });
  });

  test('isoCodeOf reads the country of a stored number', () {
    expect(isoCodeOf('+250788000001'), IsoCode.RW);
    expect(isoCodeOf('+254712345678'), IsoCode.KE);
    expect(isoCodeOf('garbage', fallback: IsoCode.UG), IsoCode.UG);
  });

  group('countries', () {
    test('Rwanda (+250) is the default and listed first', () {
      expect(countries.first, rwanda);
      expect(rwanda.dialCode, '+250');
    });

    test('flag emoji is built from the ISO code', () {
      expect(rwanda.flag, '\u{1F1F7}\u{1F1FC}');
    });

    test('every country has a unique ISO code', () {
      final codes = countries.map((c) => c.iso).toSet();
      expect(codes.length, countries.length);
    });
  });
}
