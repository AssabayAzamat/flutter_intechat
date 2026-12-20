import 'package:flutter/material.dart';

import '../../core/ui/avatar.dart';
import '../../core/users/user_cache.dart';
import 'presence.dart';

/// A person's avatar that follows their profile and shows when they are online.
class UserAvatar extends StatelessWidget {
  final String userId;
  final String name;
  final String photoUrl;
  final double size;
  final bool presence;
  final Color? ringColor;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.userId,
    this.name = '',
    this.photoUrl = '',
    this.size = 44,
    this.presence = true,
    this.ringColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = UserBuilder(
      userId: userId,
      builder: (context, data) {
        final live = data?['photoUrl'] as String? ?? '';
        return AppAvatar(
          name: data?['name'] as String? ?? name,
          seed: userId,
          photoUrl: live.isNotEmpty ? live : photoUrl,
          size: size,
          ringColor: ringColor,
          online: presence && isOnline(data?['lastActiveAt'], DateTime.now()),
        );
      },
    );
    if (onTap == null) return avatar;
    return GestureDetector(onTap: onTap, child: avatar);
  }
}
