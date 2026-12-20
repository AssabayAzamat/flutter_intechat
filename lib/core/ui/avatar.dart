import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/avatar.dart' show cachedImage, initials;
import 'tokens.dart';
import 'type.dart';

/// Squircle avatar: a photo, or initials on a tone picked from [seed] (the
/// user id), with an optional presence dot and corner badge.
class AppAvatar extends StatelessWidget {
  final String name;
  final String seed;
  final String photoUrl;
  final double size;
  final bool online;
  final IconData? icon;

  /// Small mark in the bottom-right corner (count, check, plus).
  final Widget? badge;

  /// Color behind the avatar, for the ring around dot and badge.
  final Color? ringColor;
  final bool ink;

  const AppAvatar({
    super.key,
    required this.name,
    this.seed = '',
    this.photoUrl = '',
    this.size = 44,
    this.online = false,
    this.icon,
    this.badge,
    this.ringColor,
    this.ink = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    var tone = ink ? avatarTones.last : avatarTone(seed.isEmpty ? name : seed);
    // Ink on the dark theme's ink-colored ground would vanish.
    if (tone == avatarTones.last &&
        Theme.of(context).brightness == Brightness.dark) {
      tone = (background: c.ink2, foreground: tone.foreground);
    }
    final radius = BorderRadius.circular(size * 0.32);
    final letters = initials(name);
    final ring = ringColor ?? c.surface;

    final fallback = Center(
      child: icon != null || letters.isEmpty
          ? Icon(
              icon ?? LucideIcons.user,
              size: size * 0.45,
              color: tone.foreground,
            )
          : Text(
              letters,
              textScaler: TextScaler.noScaling,
              style: AppType.body(
                size * 0.34,
                weight: FontWeight.w700,
              ).copyWith(color: tone.foreground),
            ),
    );

    return Semantics(
      label: online ? '$name, online' : name,
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radius,
                child: ColoredBox(
                  color: tone.background,
                  child: photoUrl.isEmpty
                      ? fallback
                      : Image(
                          image: cachedImage(photoUrl),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        ),
                ),
              ),
            ),
            if (online)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: size * 0.3,
                  height: size * 0.3,
                  decoration: BoxDecoration(
                    color: c.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: ring, width: size > 40 ? 3 : 2),
                  ),
                ),
              ),
            if (badge != null) Positioned(right: -5, bottom: -5, child: badge!),
          ],
        ),
      ),
    );
  }
}

/// Overlapping avatars with a "+N" for the rest.
class StackedAvatars extends StatelessWidget {
  final List<({String name, String seed, String photoUrl})> people;
  final int extra;
  final double size;
  final Color? ringColor;

  const StackedAvatars({
    super.key,
    required this.people,
    this.extra = 0,
    this.size = 30,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = ringColor ?? c.surface;
    final step = size - 7;

    Widget circle(Widget child, Color color) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2),
      ),
      child: child,
    );

    Widget letters(String text, Color color) => Text(
      text,
      textScaler: TextScaler.noScaling,
      style: AppType.body(
        size * 0.34,
        weight: FontWeight.w700,
      ).copyWith(color: color),
    );

    final items = [
      for (final person in people)
        circle(
          letters(initials(person.name), avatarTone(person.seed).foreground),
          avatarTone(person.seed).background,
        ),
      if (extra > 0) circle(letters('+$extra', AppColors.onInk), c.ink2),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      width: size + step * (items.length - 1),
      height: size,
      child: Stack(
        children: [
          for (final (i, item) in items.indexed)
            Positioned(left: step * i, child: item),
        ],
      ),
    );
  }
}
