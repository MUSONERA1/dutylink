import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../auth/phone_utils.dart';
import '../profile/profile.dart';

enum ContactsAccess { granted, denied }

/// A person of the device address book: the name saved in the phone and their numbers as written.
class DeviceContact {
  const DeviceContact(this.name, this.numbers);

  final String name;
  final List<String> numbers;
}

/// Reads the device address book.
abstract class DeviceContacts {
  Future<ContactsAccess> currentAccess();
  Future<ContactsAccess> requestAccess();
  Future<List<DeviceContact>> contacts();
}

class FlutterDeviceContacts implements DeviceContacts {
  /// [web] is true in a browser, where there is no address book: access is simply "denied" and the
  /// list is empty, instead of the plugin throwing.
  FlutterDeviceContacts({bool web = kIsWeb}) : _web = web;

  final bool _web;

  ContactsAccess _map(fc.PermissionStatus s) =>
      (s == fc.PermissionStatus.granted || s == fc.PermissionStatus.limited)
      ? ContactsAccess.granted
      : ContactsAccess.denied;

  @override
  Future<ContactsAccess> currentAccess() async => _web
      ? ContactsAccess.denied
      : _map(
          await fc.FlutterContacts.permissions.check(fc.PermissionType.read),
        );

  @override
  Future<ContactsAccess> requestAccess() async => _web
      ? ContactsAccess.denied
      : _map(
          await fc.FlutterContacts.permissions.request(fc.PermissionType.read),
        );

  @override
  Future<List<DeviceContact>> contacts() async {
    if (_web) return const [];
    final contacts = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.name, fc.ContactProperty.phone},
    );
    return [
      for (final c in contacts)
        if (c.phones.isNotEmpty)
          DeviceContact(c.displayName ?? '', [
            for (final p in c.phones) p.number,
          ]),
    ];
  }
}

/// A registered DutyLink user found through the address book.
class ContactMatch {
  const ContactMatch({
    required this.id,
    required this.displayName,
    this.photoPath,
    this.about,
    this.phone,
    this.savedName,
  });

  final String id;

  /// The name the person gave themselves in DutyLink.
  final String displayName;
  final String? photoPath;
  final String? about;

  /// Their number as found in my address book (E.164).
  final String? phone;

  /// The name I saved them under in my phone, if any.
  final String? savedName;

  /// What I call them: the name saved in my phone first, as WhatsApp does.
  String get name => (savedName != null && savedName!.trim().isNotEmpty)
      ? savedName!
      : displayName;

  factory ContactMatch.fromJson(Map<String, dynamic> json) => ContactMatch(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
    photoPath: json['photo_url'] as String?,
    about: json['about'] as String?,
    phone: json['phone'] as String?,
  );

  ContactMatch withSavedName(String? name) => ContactMatch(
    id: id,
    displayName: displayName,
    photoPath: photoPath,
    about: about,
    phone: phone,
    savedName: name,
  );
}

/// A contact of my phone who is not on DutyLink yet: I can invite them.
class InviteContact {
  const InviteContact({required this.name, required this.phone});

  final String name;

  /// E.164.
  final String phone;
}

/// My address book as DutyLink sees it: who is on it, and whom I can invite.
class AddressBook {
  const AddressBook({required this.onDutyLink, required this.toInvite});

  static const empty = AddressBook(onDutyLink: [], toInvite: []);

  final List<ContactMatch> onDutyLink;
  final List<InviteContact> toInvite;
}

typedef MatchCall =
    Future<List<Map<String, dynamic>>> Function(List<String> phones);

/// Finds which contacts are on DutyLink. Numbers go to the server over TLS,
/// are hashed with a secret pepper there, and are never stored.
class ContactsService {
  ContactsService(this._device, this._match);

  factory ContactsService.supabase(SupabaseClient client) =>
      ContactsService(FlutterDeviceContacts(), (phones) async {
        final data = await client.rpc(
          'match_contacts',
          params: {'phones': phones},
        );
        return (data as List).cast<Map<String, dynamic>>();
      });

  final DeviceContacts _device;
  final MatchCall _match;

  Future<ContactsAccess> access() => _device.currentAccess();
  Future<ContactsAccess> requestAccess() => _device.requestAccess();

  Future<List<ContactMatch>> findOnDutyLink({
    required IsoCode defaultCountry,
    String? ownE164,
  }) async => (await addressBook(
    defaultCountry: defaultCountry,
    ownE164: ownE164,
  )).onDutyLink;

  /// Everybody in the phone with a number: those on DutyLink (with the name saved in the phone) and
  /// the others, to invite. Each number is sent once; a person with two numbers is listed once.
  Future<AddressBook> addressBook({
    required IsoCode defaultCountry,
    String? ownE164,
  }) async {
    final nameOf = <String, String>{};
    for (final c in await _device.contacts()) {
      for (final e164 in normalizeContactNumbers(
        c.numbers,
        defaultCountry: defaultCountry,
        ownE164: ownE164,
      )) {
        nameOf.putIfAbsent(e164, () => c.name.trim());
      }
    }
    if (nameOf.isEmpty) return AddressBook.empty;
    final numbers = nameOf.keys.toList()..sort();
    final found = [
      for (final row in await _match(numbers))
        ContactMatch.fromJson(
          row,
        ).withSavedName(nameOf[row['phone'] as String?]),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final taken = {for (final f in found) ?f.phone};
    final invitedNames = <String>{};
    final invite = <InviteContact>[
      for (final e in nameOf.entries)
        if (!taken.contains(e.key) &&
            e.value.isNotEmpty &&
            invitedNames.add(e.value.toLowerCase()))
          InviteContact(name: e.value, phone: e.key),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return AddressBook(onDutyLink: found, toInvite: invite);
  }

  /// One number typed by hand (adding a member who is not in my contacts): the person, if on
  /// DutyLink. Null when the number is not valid or nobody uses it.
  Future<ContactMatch?> findNumber(
    String typed, {
    required IsoCode defaultCountry,
  }) async {
    final e164 = toE164(typed, country: defaultCountry);
    if (e164 == null) return null;
    final rows = await _match([e164]);
    return rows.isEmpty ? null : ContactMatch.fromJson(rows.first);
  }
}

final contactsServiceProvider = Provider<ContactsService>(
  (ref) => ContactsService.supabase(ref.watch(supabaseClientProvider)),
);

final contactsAccessProvider = FutureProvider.autoDispose<ContactsAccess>(
  (ref) => ref.watch(contactsServiceProvider).access(),
);

/// The country numbers without a country code belong to: the country of my own number.
final myCountryProvider = FutureProvider.autoDispose<IsoCode>((ref) async {
  final own = (await ref.watch(profileProvider.future))?.phoneE164;
  return own == null ? IsoCode.RW : isoCodeOf(own);
});

/// My address book: who is on DutyLink and whom to invite; empty until contacts access is allowed.
final addressBookProvider = FutureProvider.autoDispose<AddressBook>((
  ref,
) async {
  final service = ref.watch(contactsServiceProvider);
  if (await service.access() != ContactsAccess.granted) {
    return AddressBook.empty;
  }
  final own = (await ref.watch(profileProvider.future))?.phoneE164;
  return service.addressBook(
    defaultCountry: await ref.watch(myCountryProvider.future),
    ownE164: own,
  );
});

/// "Contacts on DutyLink": empty until the user has allowed contacts access.
final contactsOnDutyLinkProvider =
    FutureProvider.autoDispose<List<ContactMatch>>(
      (ref) async => (await ref.watch(addressBookProvider.future)).onDutyLink,
    );
