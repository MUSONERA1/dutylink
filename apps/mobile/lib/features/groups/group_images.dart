import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import 'group_image_editor.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import '../../core/pictures.dart';

/// The banner of a group is stored beside its photo as `<group id>/banner.jpg` in the same
/// private bucket (the admin writes it, members read it). No banner means a plain tinted one.
final groupBannerUrlProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, groupId) async {
      try {
        return await ref
            .watch(supabaseClientProvider)
            .storage
            .from('group-photos')
            .createSignedUrl('$groupId/banner.jpg', 3600);
      } catch (_) {
        // Not set, or offline: the kept banner if there is one.
        return PictureStore.instance.offlineUrl(
          'group-photos',
          '$groupId/banner.jpg',
        );
      }
    });

/// Picks a picture from the gallery, lets the person crop it and see the result, and only then
/// saves it as the banner of the group.
Future<void> pickAndUploadGroupBanner(
  BuildContext context,
  WidgetRef ref,
  String groupId, {
  required String groupName,
}) async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return;
  final picked = await file.readAsBytes();
  if (!context.mounted) return;
  final bytes = await editGroupImage(
    context,
    picked: picked,
    banner: true,
    groupName: groupName,
  );
  if (bytes == null) return;
  try {
    await ref
        .read(supabaseClientProvider)
        .storage
        .from('group-photos')
        .uploadBinary(
          '$groupId/banner.jpg',
          bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );
    await PictureStore.instance.forget('group-photos', '$groupId/banner.jpg');
    ref.invalidate(groupBannerUrlProvider(groupId));
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The same for the round picture of the group.
Future<void> pickAndUploadGroupPhoto(
  BuildContext context,
  WidgetRef ref,
  String groupId, {
  required String groupName,
}) async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return;
  final picked = await file.readAsBytes();
  if (!context.mounted) return;
  final bytes = await editGroupImage(
    context,
    picked: picked,
    banner: false,
    groupName: groupName,
  );
  if (bytes == null) return;
  try {
    await ref.read(groupsApiProvider).uploadGroupPhoto(groupId, bytes);
    ref.invalidate(myGroupsProvider);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// A picture on the whole screen: pinch to zoom, drag to move.
class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen({super.key, required this.url, required this.title});

  final String url;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 5,
          child: Image(
            image: StoredNetworkImage(url),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const CircularProgressIndicator(color: Colors.white),
            errorBuilder: (_, _, _) =>
                const Icon(Icons.broken_image, color: Colors.white, size: 64),
          ),
        ),
      ),
    );
  }
}

/// Tapping a group's picture or banner offers two things: look at the picture, or open the
/// group. Without a picture it goes straight to the group.
Future<void> showGroupImageActions(
  BuildContext context, {
  required String groupId,
  required String groupName,
  required String? imageUrl,

  /// Already on the group's own page: "View group" is not offered.
  bool onGroupPage = false,

  /// The round picture is called the profile image; the banner is just an image.
  bool profileImage = false,
}) async {
  final l10n = AppLocalizations.of(context);
  if (imageUrl == null && !onGroupPage) {
    context.push('/groups/$groupId');
    return;
  }
  if (imageUrl == null) return;
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('view-image'),
            leading: const Icon(Icons.image_outlined),
            title: Text(profileImage ? l10n.imageViewProfile : l10n.imageView),
            onTap: () => Navigator.pop(ctx, 'image'),
          ),
          if (!onGroupPage)
            ListTile(
              key: const Key('view-group'),
              leading: const Icon(Icons.groups_outlined),
              title: Text(l10n.groupView),
              onTap: () => Navigator.pop(ctx, 'group'),
            ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'image') {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ImageViewerScreen(url: imageUrl, title: groupName),
      ),
    );
  } else {
    context.push('/groups/$groupId');
  }
}

/// A group's round picture that can be tapped: View image or View group.
class TappableGroupAvatar extends ConsumerWidget {
  const TappableGroupAvatar({
    super.key,
    required this.groupId,
    required this.name,
    this.photoPath,
    this.radius = 24,
    this.onGroupPage = false,
  });

  final String groupId;
  final String name;
  final String? photoPath;
  final double radius;
  final bool onGroupPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => showGroupImageActions(
        context,
        groupId: groupId,
        groupName: name,
        imageUrl: photoPath == null
            ? null
            : ref.read(groupPhotoUrlProvider(photoPath)).valueOrNull,
        onGroupPage: onGroupPage,
        profileImage: true,
      ),
      child: GroupAvatar(name: name, photoPath: photoPath, radius: radius),
    );
  }
}
