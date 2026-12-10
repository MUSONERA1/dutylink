import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'profile.dart';
import '../../app/ui.dart';
import '../../core/pictures.dart';

/// Round avatar: the stored photo if there is one, otherwise the initial.
class AvatarView extends ConsumerWidget {
  const AvatarView({
    super.key,
    required this.name,
    this.photoPath,
    this.radius = 24,
  });

  final String name;
  final String? photoPath;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = photoPath == null
        ? null
        : ref.watch(avatarUrlProvider(photoPath)).valueOrNull;
    if (url == null) return InitialsPicture(name: name, radius: radius);
    return CircleAvatar(
      radius: radius,
      backgroundImage: StoredNetworkImage(url),
    );
  }
}
