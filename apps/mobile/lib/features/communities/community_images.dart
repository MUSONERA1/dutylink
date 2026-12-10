import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../groups/group_image_editor.dart';
import '../groups/group_widgets.dart';
import '../../app/ui.dart';
import '../../core/pictures.dart';

/// The picture and the banner of a community live in the private "community-photos" bucket as
/// `<community id>/photo.jpg` and `<community id>/banner.jpg`. Members read, community admins
/// write. Not set means null (a plain navy tint and the first letter of the name).
Future<String?> _signed(Ref ref, String communityId, String file) async {
  try {
    return await ref
        .watch(supabaseClientProvider)
        .storage
        .from('community-photos')
        .createSignedUrl('$communityId/$file', 3600);
  } catch (_) {
    return PictureStore.instance.offlineUrl(
      'community-photos',
      '$communityId/$file',
    );
  }
}

final communityPhotoUrlProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, id) => _signed(ref, id, 'photo.jpg'));

final communityBannerUrlProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, id) => _signed(ref, id, 'banner.jpg'));

/// Picks a picture from the gallery, crops it, shows the result, and saves it as the picture
/// (round) or the banner (wide) of the community.
Future<void> pickAndUploadCommunityImage(
  BuildContext context,
  WidgetRef ref,
  String communityId, {
  required String communityName,
  required bool banner,
}) async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return;
  final picked = await file.readAsBytes();
  if (!context.mounted) return;
  final Uint8List? bytes = await editGroupImage(
    context,
    picked: picked,
    banner: banner,
    groupName: communityName,
  );
  if (bytes == null) return;
  try {
    await ref
        .read(supabaseClientProvider)
        .storage
        .from('community-photos')
        .uploadBinary(
          '$communityId/${banner ? 'banner' : 'photo'}.jpg',
          bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );
    ref.invalidate(
      banner
          ? communityBannerUrlProvider(communityId)
          : communityPhotoUrlProvider(communityId),
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The round picture of a community, or the first letter of its name.
class CommunityAvatar extends ConsumerWidget {
  const CommunityAvatar({
    super.key,
    required this.communityId,
    required this.name,
    this.radius = 22,
  });

  final String communityId;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(communityPhotoUrlProvider(communityId)).valueOrNull;
    if (url == null) return InitialsPicture(name: name, radius: radius);
    return CircleAvatar(
      radius: radius,
      backgroundImage: StoredNetworkImage(url),
    );
  }
}
