import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../auth/phone_utils.dart';
import '../profile/profile.dart';

enum ContactsAccess { granted, denied }

/// Reads phone numbers from the device address book.
abstract class DeviceContacts {
  Future<ContactsAccess> currentAccess();
  Future<ContactsAccess> requestAccess();
  Future<List<String>> phoneNumbers();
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
  Future<List<String>> phoneNumbers() async {
    if (_web) return const [];
    final contacts = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.phone},
    );
    return [
      for (final c in contacts)
        for (final p in c.phones) p.number,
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
  });

  final String id;
  final String displayName;
  final String? photoPath;
  final String? about;

  factory ContactMatch.fromJson(Map<String, dynamic> json) => ContactMatch(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
    photoPath: json['photo_url'] as String?,
    about: json['about'] as String?,
  );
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
  }) async {
    final numbers = normalizeContactNumbers(
      await _device.phoneNumbers(),
      defaultCountry: defaultCountry,
      ownE164: ownE164,
    );
    if (numbers.isEmpty) return const [];
    final rows = await _match(numbers);
    return rows.map(ContactMatch.fromJson).toList();
  }
}

final contactsServiceProvider = Provider<ContactsService>(
  (ref) => ContactsService.supabase(ref.watch(supabaseClientProvider)),
);

final contactsAccessProvider = FutureProvider.autoDispose<ContactsAccess>(
  (ref) => ref.watch(contactsServiceProvider).access(),
);

/// "Contacts on DutyLink": empty until the user has allowed contacts access.
final contactsOnDutyLinkProvider =
    FutureProvider.autoDispose<List<ContactMatch>>((ref) async {
      final service = ref.watch(contactsServiceProvider);
      if (await service.access() != ContactsAccess.granted) return const [];
      final profile = await ref.watch(profileProvider.future);
      final own = profile?.phoneE164;
      return service.findOnDutyLink(
        defaultCountry: own == null ? IsoCode.RW : isoCodeOf(own),
        ownE164: own,
      );
    });
