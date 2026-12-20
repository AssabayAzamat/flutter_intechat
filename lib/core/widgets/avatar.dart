import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../users/user_cache.dart';

/// Phones and desktops cache images on disk; browsers already cache them.
ImageProvider cachedImage(String url) =>
    kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);

/// Up to two letters for someone without a photo.
String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
}

/// A photo, or initials while it loads, fails or does not exist.
class Avatar extends StatelessWidget {
  final String name;
  final String photoUrl;
  final double radius;
  final IconData? icon;

  const Avatar({
    super.key,
    required this.name,
    this.photoUrl = '',
    this.radius = 20,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final image = photoUrl.isEmpty ? null : cachedImage(photoUrl);
    final letters = initials(name);
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      foregroundImage: image,
      onForegroundImageError: image == null ? null : (_, _) {},
      child: icon != null || letters.isEmpty
          ? Icon(icon ?? Icons.person, size: radius)
          : Text(letters, style: TextStyle(fontSize: radius * 0.7)),
    );
  }
}

/// An avatar that follows the user's profile.
class LiveAvatar extends StatelessWidget {
  final String userId;
  final String name;
  final String photoUrl;
  final double radius;
  final VoidCallback? onTap;

  const LiveAvatar({
    super.key,
    required this.userId,
    this.name = '',
    this.photoUrl = '',
    this.radius = 20,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: UserBuilder(
        userId: userId,
        builder: (context, data) {
          final live = data?['photoUrl'] as String? ?? '';
          return Avatar(
            name: data?['name'] as String? ?? name,
            photoUrl: live.isNotEmpty ? live : photoUrl,
            radius: radius,
          );
        },
      ),
    );
  }
}
