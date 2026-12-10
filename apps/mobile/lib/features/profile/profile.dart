import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../auth/auth_repository.dart';
import '../../core/pictures.dart';

class Profile {
  const Profile({
    required this.id,
    required this.phoneE164,
    required this.displayName,
    this.photoPath,
    this.about,
    this.username,
    this.locale = 'en',
  });

  final String id;
  final String phoneE164;
  final String displayName;

  /// Path inside the private "avatars" storage bucket, not a URL.
  final String? photoPath;
  final String? about;

  /// The chosen @name shown in chats (optional).
  final String? username;
  final String locale;

  /// Registration is complete once the user has chosen a name.
  bool get isComplete => displayName.trim().isNotEmpty;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    phoneE164: json['phone_e164'] as String,
    displayName: (json['display_name'] as String?) ?? '',
    photoPath: json['photo_url'] as String?,
    about: json['about'] as String?,
    username: json['username'] as String?,
    locale: (json['locale'] as String?) ?? 'en',
  );
}

abstract class ProfileRepository {
  Future<Profile?> fetchMine();
  Future<void> save({required String displayName, String? about});

  /// Uploads a JPEG avatar and stores its path on the profile.
  Future<void> uploadAvatar(Uint8List jpegBytes);

  /// A temporary signed URL for a stored avatar path.
  Future<String?> avatarUrl(String path);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  @override
  Future<Profile?> fetchMine() async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', _uid)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  @override
  Future<void> save({required String displayName, String? about}) async {
    final trimmedAbout = about?.trim();
    await _client
        .from('profiles')
        .update({
          'display_name': displayName.trim(),
          'about': (trimmedAbout == null || trimmedAbout.isEmpty)
              ? null
              : trimmedAbout,
        })
        .eq('id', _uid);
  }

  @override
  Future<void> uploadAvatar(Uint8List jpegBytes) async {
    final path = '$_uid/avatar.jpg';
    await _client.storage
        .from('avatars')
        .uploadBinary(
          path,
          jpegBytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );
    await _client.from('profiles').update({'photo_url': path}).eq('id', _uid);
  }

  @override
  Future<String?> avatarUrl(String path) async {
    try {
      return await _client.storage.from('avatars').createSignedUrl(path, 3600);
    } catch (_) {
      // Offline: the picture kept on the phone, if it was seen before.
      return PictureStore.instance.offlineUrl('avatars', path);
    }
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

/// The signed-in user's profile (null when signed out).
final profileProvider = FutureProvider<Profile?>((ref) async {
  final session = ref.watch(sessionProvider).valueOrNull;
  if (session == null) return null;
  debugPrint('[start] profile: asking (token expired: ${session.isExpired})');
  final p = await ref.watch(profileRepositoryProvider).fetchMine();
  debugPrint('[start] profile: ${p == null ? 'none' : 'loaded'}');
  return p;
});

/// Signed URL for a stored avatar path; null if none or it cannot be signed.
final avatarUrlProvider = FutureProvider.family<String?, String?>((
  ref,
  path,
) async {
  if (path == null) return null;
  return ref.watch(profileRepositoryProvider).avatarUrl(path);
});
