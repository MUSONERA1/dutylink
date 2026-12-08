import 'package:dutylink/features/contacts/contacts_screen.dart';
import 'package:dutylink/features/contacts/contacts_service.dart';
import 'package:dutylink/features/contacts/contacts_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

void main() {
  const book = AddressBook(
    onDutyLink: [
      ContactMatch(
        id: 'u2',
        displayName: 'Bob N.',
        phone: '+250788000002',
        savedName: 'Sergeant Bob',
        about: 'On duty',
      ),
      ContactMatch(id: 'u3', displayName: 'Carol', phone: '+250788000003'),
    ],
    toInvite: [InviteContact(name: 'Mama', phone: '+250788000005')],
  );

  Future<void> pump(WidgetTester tester) => pumpScreen(
    tester,
    const ContactsScreen(),
    api: FakeGroupsApi(),
    overrides: [
      contactsAccessProvider.overrideWith(
        (ref) async => ContactsAccess.granted,
      ),
      addressBookProvider.overrideWith((ref) async => book),
    ],
  );

  testWidgets('contacts as WhatsApp shows them: saved names, then invites', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('On DutyLink (2)'), findsOneWidget);
    // The name saved in my phone, with what they wrote about themselves.
    expect(find.text('Sergeant Bob'), findsOneWidget);
    expect(find.text('On duty'), findsOneWidget);
    expect(find.text('Carol'), findsOneWidget);
    expect(find.text('Invite to DutyLink (1)'), findsOneWidget);
    expect(find.text('Mama'), findsOneWidget);
    expect(find.byKey(const Key('invite-sms-+250788000005')), findsOneWidget);
  });

  testWidgets('search by name or number', (tester) async {
    await pump(tester);
    await tester.enterText(find.byKey(const Key('contacts-search')), 'serg');
    await tester.pump();
    expect(find.text('Sergeant Bob'), findsOneWidget);
    expect(find.text('Carol'), findsNothing);
    expect(find.text('Mama'), findsNothing);
    await tester.enterText(find.byKey(const Key('contacts-search')), '000005');
    await tester.pump();
    expect(find.text('Mama'), findsOneWidget);
    expect(find.text('Sergeant Bob'), findsNothing);
  });

  testWidgets('Chats shows my contacts on DutyLink in a row, by first name', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const Scaffold(body: ContactsStrip()),
      api: FakeGroupsApi(),
      overrides: [
        contactsAccessProvider.overrideWith(
          (ref) async => ContactsAccess.granted,
        ),
        addressBookProvider.overrideWith((ref) async => book),
      ],
    );
    expect(find.byKey(const Key('contacts-strip')), findsOneWidget);
    expect(find.text('Sergeant'), findsOneWidget); // first name as saved
    expect(find.text('Carol'), findsOneWidget);
    expect(find.byKey(const Key('contacts-see-all')), findsOneWidget);
  });

  testWidgets('before contacts are allowed, Chats offers to allow them', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const Scaffold(body: ContactsStrip()),
      api: FakeGroupsApi(),
      overrides: [
        contactsAccessProvider.overrideWith(
          (ref) async => ContactsAccess.denied,
        ),
      ],
    );
    expect(find.byKey(const Key('contacts-allow-card')), findsOneWidget);
  });
}
