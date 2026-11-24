import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class Country {
  const Country(this.name, this.iso, this.dialCode);

  final String name;
  final IsoCode iso;

  /// With the leading plus, e.g. "+250".
  final String dialCode;

  /// Flag emoji built from the two-letter ISO code.
  String get flag =>
      String.fromCharCodes(iso.name.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

const rwanda = Country('Rwanda', IsoCode.RW, '+250');

/// Default first (spec FR-1: +250 Rwanda), then East Africa and common countries.
const countries = <Country>[
  rwanda,
  Country('Burundi', IsoCode.BI, '+257'),
  Country('Democratic Republic of the Congo', IsoCode.CD, '+243'),
  Country('Ethiopia', IsoCode.ET, '+251'),
  Country('Kenya', IsoCode.KE, '+254'),
  Country('South Sudan', IsoCode.SS, '+211'),
  Country('Tanzania', IsoCode.TZ, '+255'),
  Country('Uganda', IsoCode.UG, '+256'),
  Country('Ghana', IsoCode.GH, '+233'),
  Country('Nigeria', IsoCode.NG, '+234'),
  Country('South Africa', IsoCode.ZA, '+27'),
  Country('Zambia', IsoCode.ZM, '+260'),
  Country('Zimbabwe', IsoCode.ZW, '+263'),
  Country('Egypt', IsoCode.EG, '+20'),
  Country('Morocco', IsoCode.MA, '+212'),
  Country('United Arab Emirates', IsoCode.AE, '+971'),
  Country('India', IsoCode.IN, '+91'),
  Country('Belgium', IsoCode.BE, '+32'),
  Country('France', IsoCode.FR, '+33'),
  Country('Germany', IsoCode.DE, '+49'),
  Country('United Kingdom', IsoCode.GB, '+44'),
  Country('Canada', IsoCode.CA, '+1'),
  Country('United States', IsoCode.US, '+1'),
];
