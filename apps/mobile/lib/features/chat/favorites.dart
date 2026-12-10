import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/offline.dart';

/// The chats a person starred, kept on this phone (like the chosen language). Switching to
/// another phone starts with no favourites.
class FavoriteChats extends StateNotifier<Set<String>> {
  FavoriteChats(this._store) : super(const {}) {
    _load();
  }

  static const _key = 'settings.favorite-chats';
  final OfflineStore _store;

  Future<void> _load() async {
    try {
      final v = await _store.get(_key);
      if (v is List) state = v.whereType<String>().toSet();
    } catch (_) {
      // No favourites remembered.
    }
  }

  Future<void> toggle(String conversationId) async {
    final next = {...state};
    if (!next.remove(conversationId)) next.add(conversationId);
    state = next;
    try {
      await _store.put(_key, next.toList());
    } catch (_) {
      // The star still works until the app closes.
    }
  }
}

final favoriteChatsProvider = StateNotifierProvider<FavoriteChats, Set<String>>(
  (ref) => FavoriteChats(ref.watch(offlineStoreProvider)),
);

/// ALL, GROUPS or FAVORITES: which chats the Chats tab shows.
final chatFilterProvider = StateProvider<String>((ref) => 'ALL');

/// What is typed in the search of Chats (null: the search is closed).
final chatSearchProvider = StateProvider<String?>((ref) => null);
