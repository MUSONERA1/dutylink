import 'package:dutylink/core/offline.dart';
import 'package:dutylink/features/contacts/contacts_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the app in a browser', () {
    test(
      'the offline cache stays in memory (a browser has no app folder)',
      () async {
        final store = defaultOfflineStore(web: true);
        expect(store, isA<MemoryOfflineStore>());
        await store.put('my-duties', {'a': 1});
        expect(await store.get('my-duties'), {'a': 1});
        await store.clear();
        expect(await store.get('my-duties'), isNull);
      },
    );

    test('on a phone the cache is kept in files', () {
      expect(defaultOfflineStore(web: false), isA<FileOfflineStore>());
    });

    test(
      'contacts are simply not available in a browser, not an error',
      () async {
        final contacts = FlutterDeviceContacts(web: true);
        expect(await contacts.currentAccess(), ContactsAccess.denied);
        expect(await contacts.requestAccess(), ContactsAccess.denied);
        expect(await contacts.phoneNumbers(), isEmpty);
      },
    );
  });
}
