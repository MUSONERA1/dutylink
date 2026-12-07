import 'package:dutylink/features/contacts/contacts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class FakeDevice implements DeviceContacts {
  FakeDevice(this.people, {this.access = ContactsAccess.granted});

  /// Each contact with numbers written as people write them.
  final List<DeviceContact> people;
  ContactsAccess access;

  @override
  Future<ContactsAccess> currentAccess() async => access;

  @override
  Future<ContactsAccess> requestAccess() async => access;

  @override
  Future<List<DeviceContact>> contacts() async => people;
}

/// One contact per number, named after it (for tests about numbers only).
FakeDevice numbersOnly(List<String> numbers) => FakeDevice([
  for (final n in numbers) DeviceContact('Contact $n', [n]),
]);

void main() {
  test(
    'sends only normalised, de-duplicated numbers and maps matches',
    () async {
      List<String>? sent;
      final service = ContactsService(
        numbersOnly(['0788000002', '+250 788 000 002', '0788000003', 'junk']),
        (phones) async {
          sent = phones;
          return [
            {
              'phone': '+250788000002',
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

  test('like WhatsApp: my saved names, and the others to invite', () async {
    final service = ContactsService(
      FakeDevice([
        const DeviceContact('Sergeant Bob', ['0788 000 002', '0722000009']),
        const DeviceContact('Mama', ['+250788000005']),
        const DeviceContact('Erin', ['0788000006']),
        // The same person saved twice: invited once.
        const DeviceContact('Erin', ['0788000007']),
      ]),
      (phones) async => [
        {'phone': '+250788000002', 'id': 'u2', 'display_name': 'Bob N.'},
      ],
    );
    final book = await service.addressBook(
      defaultCountry: IsoCode.RW,
      ownE164: '+250788000001',
    );
    expect(book.onDutyLink.single.name, 'Sergeant Bob');
    expect(book.onDutyLink.single.displayName, 'Bob N.');
    expect(book.onDutyLink.single.phone, '+250788000002');
    // Bob's second number is not offered for an invitation: he is listed once, as on DutyLink.
    expect(book.toInvite.map((c) => '${c.name} ${c.phone}'), [
      'Erin +250788000006',
      'Mama +250788000005',
      'Sergeant Bob +250722000009',
    ]);
  });

  test('a typed number finds the person, or nobody', () async {
    final asked = <List<String>>[];
    final service = ContactsService(FakeDevice([]), (phones) async {
      asked.add(phones);
      return phones.first == '+250788000003'
          ? [
              {'phone': '+250788000003', 'id': 'u3', 'display_name': 'Carol'},
            ]
          : [];
    });
    final carol = await service.findNumber(
      '0788 000 003',
      defaultCountry: IsoCode.RW,
    );
    expect(carol?.id, 'u3');
    expect(
      await service.findNumber('0788000004', defaultCountry: IsoCode.RW),
      isNull,
    );
    expect(await service.findNumber('12', defaultCountry: IsoCode.RW), isNull);
    expect(asked, [
      ['+250788000003'],
      ['+250788000004'],
    ]);
  });

  test('never sends the own number', () async {
    List<String>? sent;
    final service = ContactsService(numbersOnly(['0788000001']), (
      phones,
    ) async {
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
