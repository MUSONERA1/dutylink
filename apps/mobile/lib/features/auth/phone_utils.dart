import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Normalises [input] to E.164 (e.g. "+250788000001").
///
/// Numbers without a "+" are read as national numbers of [country], so a
/// Rwandan "0788 000 001" becomes "+250788000001". Returns null when the
/// number is not a valid phone number.
String? toE164(String input, {required IsoCode country}) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  try {
    final phone = PhoneNumber.parse(trimmed, callerCountry: country);
    if (!phone.isValid()) return null;
    return '+${phone.countryCode}${phone.nsn}';
  } catch (_) {
    return null;
  }
}

/// Normalises raw address-book numbers: valid ones only, de-duplicated, never
/// the user's own number. The list is what gets sent to match_contacts.
List<String> normalizeContactNumbers(
  Iterable<String> raw, {
  required IsoCode defaultCountry,
  String? ownE164,
}) {
  final result = <String>{};
  for (final number in raw) {
    final e164 = toE164(number, country: defaultCountry);
    if (e164 != null && e164 != ownE164) result.add(e164);
  }
  return result.toList()..sort();
}

/// Country of a stored E.164 number, falling back to [fallback].
IsoCode isoCodeOf(String e164, {IsoCode fallback = IsoCode.RW}) {
  try {
    return PhoneNumber.parse(e164).isoCode;
  } catch (_) {
    return fallback;
  }
}
