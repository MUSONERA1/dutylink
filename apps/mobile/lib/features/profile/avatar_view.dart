import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'profile.dart';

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
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundImage: url == null ? null : NetworkImage(url),
      child: url == null
          ? Text(initial, style: TextStyle(fontSize: radius * 0.8))
          : null,
    );
  }
}
