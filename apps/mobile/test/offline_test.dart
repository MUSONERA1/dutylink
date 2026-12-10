import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:dutylink/core/locale.dart';
import 'package:dutylink/core/offline.dart';
import 'package:dutylink/features/shell/offline_banner.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('CachingRpc', () {
    test(
      'keeps the last answer and serves it when the network is down',
      () async {
        final store = MemoryOfflineStore();
        var down = false;
        final states = <bool>[];
        final rpc = CachingRpc(
          (fn, params) async {
            if (down) throw const SocketException('Failed host lookup');
            return [
              {'id': 'a', 'fn': fn},
            ];
          },
          store,
          onOffline: states.add,
        );

        expect(await rpc.call('k', 'my_duties'), isNotEmpty);
        down = true;
        final cached = await rpc.call('k', 'my_duties') as List;
        expect((cached.first as Map)['id'], 'a');
        expect(states, [false, true]);
      },
    );

    test('with nothing saved the network error is shown, not hidden', () async {
      final rpc = CachingRpc(
        (fn, params) async => throw TimeoutException('slow'),
        MemoryOfflineStore(),
      );
      expect(() => rpc.call('k', 'f'), throwsA(isA<TimeoutException>()));
    });

    test('a refusal from the server is never replaced by old data', () async {
      final store = MemoryOfflineStore();
      await store.put('k', ['old']);
      final rpc = CachingRpc(
        (fn, params) async =>
            throw const PostgrestException(message: 'no', code: '42501'),
        store,
      );
      expect(() => rpc.call('k', 'f'), throwsA(isA<PostgrestException>()));
    });
  });

  group('Outbox', () {
    test('sends in order when the connection is back', () async {
      final box = Outbox(MemoryOfflineStore());
      await box.add({'n': 1});
      await box.add({'n': 2});
      final sent = <int>[];
      final n = await box.flush((e) async => sent.add(e['n'] as int));
      expect(n, 2);
      expect(sent, [1, 2]);
      expect(await box.pending(), isEmpty);
    });

    test('stops at a network failure and keeps the rest, in order', () async {
      final box = Outbox(MemoryOfflineStore());
      for (final n in [1, 2, 3]) {
        await box.add({'n': n});
      }
      var calls = 0;
      await box.flush((e) async {
        calls++;
        if (e['n'] == 2) throw const SocketException('down');
      });
      expect(calls, 2);
      expect((await box.pending()).map((e) => e['n']), [2, 3]);
    });

    test(
      'drops an entry the server refuses so it cannot block the rest',
      () async {
        final box = Outbox(MemoryOfflineStore());
        await box.add({'n': 1});
        await box.add({'n': 2});
        final sent = <int>[];
        await box.flush((e) async {
          if (e['n'] == 1) {
            throw const PostgrestException(message: 'gone', code: 'PT404');
          }
          sent.add(e['n'] as int);
        });
        expect(sent, [2]);
        expect(await box.pending(), isEmpty);
      },
    );
  });

  group('FileOfflineStore', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('dl_offline'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('round-trips JSON and survives a damaged file', () async {
      final store = FileOfflineStore(dir);
      await store.put('my_duties:2026-12-01', [
        {'a': 1},
      ]);
      expect(await store.get('my_duties:2026-12-01'), [
        {'a': 1},
      ]);
      expect(await store.get('missing'), isNull);

      final file = Directory(
        '${dir.path}${Platform.pathSeparator}offline',
      ).listSync().whereType<File>().first;
      file.writeAsStringSync('{broken');
      expect(await store.get('my_duties:2026-12-01'), isNull);
    });

    test('sign-out wipes the person\'s data but keeps the language', () async {
      final store = FileOfflineStore(dir);
      await store.put('my_duties:x', ['secret']);
      await store.put('outbox', [
        {'n': 1},
      ]);
      await store.put('settings.locale', 'fr');
      await store.clear();
      expect(await store.get('my_duties:x'), isNull);
      expect(await store.get('outbox'), isNull);
      expect(await store.get('settings.locale'), 'fr');
    });
  });

  group('banner and languages', () {
    Widget app(ProviderContainer c, Widget child, {Locale? locale}) =>
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...flutterDelegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: child),
          ),
        );

    testWidgets('shows nothing online, words and an icon offline', (t) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await t.pumpWidget(app(c, const OfflineBanner()));
      expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);

      c.read(offlineProvider.notifier).state = true;
      c.read(outboxCountProvider.notifier).state = 2;
      await t.pump();
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.textContaining('You are offline'), findsOneWidget);
      expect(find.textContaining('2 actions waiting'), findsOneWidget);
    });

    testWidgets('French and Kinyarwanda show their own text', (t) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(offlineProvider.notifier).state = true;
      await t.pumpWidget(
        app(c, const OfflineBanner(), locale: const Locale('fr')),
      );
      await t.pump();
      expect(find.textContaining('hors ligne'), findsOneWidget);

      await t.pumpWidget(
        app(c, const OfflineBanner(), locale: const Locale('rw')),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('Nta interineti'), findsOneWidget);
    });

    testWidgets('the banner survives 200% text on a narrow phone', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(offlineProvider.notifier).state = true;
      c.read(outboxCountProvider.notifier).state = 12;
      await t.pumpWidget(
        app(
          c,
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: const OfflineBanner(),
          ),
          locale: const Locale('fr'),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.textContaining('12 actions'), findsOneWidget);
    });

    testWidgets('Kinyarwanda texts and dates are Kinyarwanda', (t) async {
      late AppLocalizations l10n;
      late String date;
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await t.pumpWidget(
        app(
          c,
          Builder(
            builder: (ctx) {
              l10n = AppLocalizations.of(ctx);
              // intl ships no Kinyarwanda dates: without ours this threw.
              date = DateFormat.yMMMMEEEEd(
                Localizations.localeOf(ctx).toString(),
              ).format(DateTime(2026, 12, 7));
              return const SizedBox();
            },
          ),
          locale: const Locale('rw'),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(l10n.tabSettings, 'Igenamiterere');
      expect(l10n.scheduleNew, 'Gahunda nshya');
      expect(date, 'Kuwa mbere, 7 Ukuboza 2026');
    });

    test('the chosen language is remembered', () async {
      final store = MemoryOfflineStore();
      final controller = LocaleController(store);
      await controller.choose(const Locale('fr'));
      expect(controller.state, const Locale('fr'));
      final again = LocaleController(store);
      await Future<void>.delayed(Duration.zero);
      expect(again.state, const Locale('fr'));
      await controller.choose(null);
      expect(controller.state, isNull);
    });
  });

  group('translation files', () {
    final en = _arb('lib/l10n/app_en.arb');

    for (final locale in ['fr', 'rw']) {
      test('$locale has no stale keys and keeps every placeholder', () {
        final tr = _arb('lib/l10n/app_$locale.arb');
        for (final entry in tr.entries) {
          if (entry.key.startsWith('@')) continue;
          expect(
            en.containsKey(entry.key),
            isTrue,
            reason: 'stale ${entry.key}',
          );
          final declared =
              (en['@${entry.key}'] as Map<String, dynamic>?)?['placeholders']
                  as Map<String, dynamic>? ??
              const {};
          expect(
            _placeholders(entry.value as String),
            containsAll(declared.keys),
            reason: 'placeholders of ${entry.key}',
          );
        }
      });

      test('$locale translates every text', () {
        final tr = _arb('lib/l10n/app_$locale.arb');
        final missing = en.keys
            .where((k) => !k.startsWith('@') && !tr.containsKey(k))
            .toList();
        expect(missing, isEmpty);
      });
    }
  });
}

Map<String, dynamic> _arb(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// The names between braces that are not plural/select syntax.
Set<String> _placeholders(String text) {
  const reserved = {'plural', 'select', 'other'};
  return RegExp(r'\{(\w+)[},]')
      .allMatches(text)
      .map((m) => m.group(1)!)
      .where((n) => !reserved.contains(n) && int.tryParse(n) == null)
      .toSet();
}
