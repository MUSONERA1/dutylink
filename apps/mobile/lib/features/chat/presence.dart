import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';

/// Who sees my last seen and when I am online, and whether others see "typing…" while I write.
class PresenceSettings {
  const PresenceSettings({
    this.lastSeen = 'EVERYONE',
    this.online = 'EVERYONE',
    this.typing = true,
  });

  factory PresenceSettings.fromJson(Map<String, dynamic> j) => PresenceSettings(
    lastSeen: (j['last_seen'] as String?) ?? 'EVERYONE',
    online: (j['online'] as String?) ?? 'EVERYONE',
    typing: (j['typing'] as bool?) ?? true,
  );

  /// EVERYONE, CONTACTS or NOBODY.
  final String lastSeen;

  /// EVERYONE or SAME_AS_LAST_SEEN.
  final String online;
  final bool typing;

  PresenceSettings copyWith({String? lastSeen, String? online, bool? typing}) =>
      PresenceSettings(
        lastSeen: lastSeen ?? this.lastSeen,
        online: online ?? this.online,
        typing: typing ?? this.typing,
      );
}

/// What I may see of the other person of a direct chat.
class PeerPresence {
  const PeerPresence({this.online = false, this.lastSeen});

  factory PeerPresence.fromJson(Map<String, dynamic> j) => PeerPresence(
    online: (j['online'] as bool?) ?? false,
    lastSeen: j['last_seen_at'] == null
        ? null
        : DateTime.parse(j['last_seen_at'] as String).toLocal(),
  );

  final bool online;

  /// Null when they keep it hidden (or I keep mine hidden from them).
  final DateTime? lastSeen;
}

abstract class PresenceApi {
  /// DutyLink is open on this phone ([online]) or went to the background.
  Future<void> setOnline(bool online);
  Future<PresenceSettings> settings();
  Future<void> saveSettings(PresenceSettings settings);
  Future<PeerPresence> chatPresence(String conversationId);
}

class SupabasePresenceApi implements PresenceApi {
  SupabasePresenceApi(this._ref);

  final Ref _ref;

  @override
  Future<void> setOnline(bool online) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc('set_online', params: {'p_online': online});
  }

  @override
  Future<PresenceSettings> settings() async => PresenceSettings.fromJson(
    await _ref.read(supabaseClientProvider).rpc('my_presence_settings')
        as Map<String, dynamic>,
  );

  @override
  Future<void> saveSettings(PresenceSettings s) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc(
          'set_presence_settings',
          params: {
            'p_last_seen': s.lastSeen,
            'p_online': s.online,
            'p_typing': s.typing,
          },
        );
  }

  @override
  Future<PeerPresence> chatPresence(String conversationId) async =>
      PeerPresence.fromJson(
        await _ref
                .read(supabaseClientProvider)
                .rpc(
                  'chat_presence',
                  params: {'p_conversation': conversationId},
                )
            as Map<String, dynamic>,
      );
}

final presenceApiProvider = Provider<PresenceApi>(
  (ref) => SupabasePresenceApi(ref),
);

/// My choices, kept on the server so they follow me to every phone.
class PresenceSettingsNotifier extends AsyncNotifier<PresenceSettings> {
  @override
  Future<PresenceSettings> build() => ref.watch(presenceApiProvider).settings();

  Future<void> save(PresenceSettings next) async {
    final before = state.valueOrNull;
    state = AsyncData(next);
    try {
      await ref.read(presenceApiProvider).saveSettings(next);
    } catch (_) {
      if (before != null) state = AsyncData(before);
      rethrow;
    }
  }
}

final presenceSettingsProvider =
    AsyncNotifierProvider<PresenceSettingsNotifier, PresenceSettings>(
      PresenceSettingsNotifier.new,
    );

/// The other person of a direct chat, asked again every 20 seconds while the chat is open.
final chatPresenceProvider = StreamProvider.autoDispose
    .family<PeerPresence, String>((ref, conversationId) {
      final api = ref.watch(presenceApiProvider);
      final out = StreamController<PeerPresence>();
      Future<void> ask() async {
        PeerPresence p;
        try {
          p = await api.chatPresence(conversationId);
        } catch (_) {
          // Not known for now (offline): nothing is shown.
          p = const PeerPresence();
        }
        if (!out.isClosed) out.add(p);
      }

      unawaited(ask());
      final timer = Timer.periodic(const Duration(seconds: 20), (_) => ask());
      ref.onDispose(() {
        timer.cancel();
        out.close();
      });
      return out.stream;
    });

/// Tells the server that DutyLink is open, every 30 seconds while it is in front, and that it
/// left when it goes to the background. Watched by the signed-in shell.
final presenceKeeperProvider = Provider<void>((ref) {
  final keeper = _PresenceKeeper(ref.watch(presenceApiProvider));
  ref.onDispose(keeper.dispose);
});

class _PresenceKeeper with WidgetsBindingObserver {
  _PresenceKeeper(this._api) {
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  final PresenceApi _api;
  Timer? _timer;

  void _say(bool online) => unawaited(
    Future.sync(() => _api.setOnline(online)).catchError((Object _) {}),
  );

  void _open() {
    _say(true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _say(true));
  }

  void _left() {
    _timer?.cancel();
    _timer = null;
    _say(false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _open();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_timer != null) _left();
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_timer != null) _left();
  }
}

/// "online", "last seen today at 14:05", "last seen yesterday at 09:12", "last seen Dec 7 at 18:00",
/// or null when nothing may be shown.
String? presenceLine(
  AppLocalizations l10n,
  String locale,
  PeerPresence p, {
  DateTime? now,
}) {
  if (p.online) return l10n.chatOnline;
  final seen = p.lastSeen;
  if (seen == null) return null;
  final today = now ?? DateTime.now();
  final time = DateFormat.Hm(locale).format(seen);
  final days = DateTime(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime(seen.year, seen.month, seen.day)).inDays;
  if (days <= 0) return l10n.chatLastSeenToday(time);
  if (days == 1) return l10n.chatLastSeenYesterday(time);
  final date = days < 7
      ? DateFormat.EEEE(locale).format(seen)
      : DateFormat.MMMd(locale).format(seen);
  return l10n.chatLastSeenOn(date, time);
}
