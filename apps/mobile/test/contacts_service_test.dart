import 'package:dutylink/features/contacts/contacts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class FakeDevice implements DeviceContacts {
  FakeDevice(this.numbers, {this.access = ContactsAccess.granted});

  final List<String> numbers;
  ContactsAccess access;

  @override
  Future<ContactsAccess> currentAccess() async => access;

  @override
  Future<ContactsAccess> requestAccess() async => access;

  @override
  Future<List<String>> phoneNumbers() async => numbers;
}

void main() {
  test(
    'sends only normalised, de-duplicated numbers and maps matches',
    () async {
      List<String>? sent;
      final service = ContactsService(
        FakeDevice(['0788000002', '+250 788 000 002', '0788000003', 'junk']),
        (phones) async {
          sent = phones;
          return [
            {
              'id': 'u2',
              'display_name': 'Bob',
              'photo_url': null,
              'about': 'On duty',
            },
          ];
        },
      );

      final result = await service.findOnDutyLink(
        defaultCountry: IsoCode.RW,
        ownE164: '+250788000001',
      );

      expect(sent, ['+250788000002', '+250788000003']);
      expect(result, hasLength(1));
      expect(result.single.displayName, 'Bob');
      expect(result.single.about, 'On duty');
    },
  );

  test('never sends the own number', () async {
    List<String>? sent;
    final service = ContactsService(FakeDevice(['0788000001']), (phones) async {
      sent = phones;
      return [];
    });
    await service.findOnDutyLink(
      defaultCountry: IsoCode.RW,
      ownE164: '+250788000001',
    );
    expect(sent, isNull); // nothing left to look up, so no request at all
  });

  test('makes no request when the address book is empty', () async {
    var calls = 0;
    final service = ContactsService(FakeDevice([]), (phones) async {
      calls++;
      return [];
    });
    expect(await service.findOnDutyLink(defaultCountry: IsoCode.RW), isEmpty);
    expect(calls, 0);
  });

  test('reports the permission state', () async {
    final service = ContactsService(
      FakeDevice([], access: ContactsAccess.denied),
      (_) async => [],
    );
    expect(await service.access(), ContactsAccess.denied);
  });
}
