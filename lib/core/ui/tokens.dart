import 'package:flutter/material.dart';

/// Colors of "InteChat 2.0". Read them with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color ink;
  final Color ink2;
  final Color callTile;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color textFaint;
  final Color border;
  final Color divider;
  final Color primary;
  final Color primaryStrong;
  final Color primarySoft;
  final Color primarySoftBorder;
  final Color link;
  final Color onPrimarySoft;
  final Color live;
  final Color liveSoft;
  final Color liveText;
  final Color success;
  final Color successText;
  final Color successSoft;
  final Color danger;
  final Color dangerText;
  final Color starFill;
  final Color starStroke;
  final Color codeBlock;
  final Color bubble;
  final Color highlightRow;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.ink2,
    required this.callTile,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.textFaint,
    required this.border,
    required this.divider,
    required this.primary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.primarySoftBorder,
    required this.link,
    required this.onPrimarySoft,
    required this.live,
    required this.liveSoft,
    required this.liveText,
    required this.success,
    required this.successText,
    required this.successSoft,
    required this.danger,
    required this.dangerText,
    required this.starFill,
    required this.starStroke,
    required this.codeBlock,
    required this.bubble,
    required this.highlightRow,
  });

  static const light = AppColors(
    background: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    ink: Color(0xFF12141D),
    ink2: Color(0xFF2A2E3D),
    callTile: Color(0xFF1E2233),
    text: Color(0xFF12141D),
    textSecondary: Color(0xFF3A3F4E),
    textMuted: Color(0xFF5B6070),
    textFaint: Color(0xFF8A90A2),
    border: Color(0xFFE4E6EB),
    divider: Color(0xFFEEF0F4),
    primary: Color(0xFF3D5AFE),
    primaryStrong: Color(0xFF2A3FD1),
    primarySoft: Color(0xFFEEF1FF),
    primarySoftBorder: Color(0xFFDCE3FF),
    link: Color(0xFF3D5AFE),
    onPrimarySoft: Color(0xFF2A3FD1),
    live: Color(0xFFFF6B3D),
    liveSoft: Color(0xFFFFE8DF),
    liveText: Color(0xFFB93A0E),
    success: Color(0xFF16A34A),
    successText: Color(0xFF0F7A3A),
    successSoft: Color(0xFFE3F6EA),
    danger: Color(0xFFC8323A),
    dangerText: Color(0xFFB42A31),
    starFill: Color(0xFFFFC94D),
    starStroke: Color(0xFFC77700),
    codeBlock: Color(0xFF12141D),
    bubble: Color(0xFFF4F5F7),
    highlightRow: Color(0xFFF7F8FF),
  );

  static const dark = AppColors(
    background: Color(0xFF12141D),
    surface: Color(0xFF1A1D29),
    surfaceRaised: Color(0xFF1E2233),
    ink: Color(0xFF0B0D14),
    ink2: Color(0xFF2A2E3D),
    callTile: Color(0xFF1E2233),
    text: Color(0xFFE6E8F0),
    textSecondary: Color(0xFFC3C7D6),
    textMuted: Color(0xFF9AA0B4),
    textFaint: Color(0xFF737A8F),
    border: Color(0xFF262A3A),
    divider: Color(0xFF222636),
    primary: Color(0xFF3D5AFE),
    primaryStrong: Color(0xFF2A3FD1),
    primarySoft: Color(0xFF232A4A),
    primarySoftBorder: Color(0xFF333D6B),
    link: Color(0xFF7C93FF),
    onPrimarySoft: Color(0xFFB8C4FF),
    live: Color(0xFFFF6B3D),
    liveSoft: Color(0xFF3A231C),
    liveText: Color(0xFFFF9C7C),
    success: Color(0xFF16A34A),
    successText: Color(0xFF5BD68A),
    successSoft: Color(0xFF15301F),
    danger: Color(0xFFC8323A),
    dangerText: Color(0xFFFF8A90),
    starFill: Color(0xFFFFC94D),
    starStroke: Color(0xFFC77700),
    codeBlock: Color(0xFF0B0D14),
    bubble: Color(0xFF1E2233),
    highlightRow: Color(0xFF1B1F30),
  );

  /// Text on the dark "feature" blocks (live banner, code, call stage).
  static const onInk = Color(0xFFFFFFFF);
  static const onInkMuted = Color(0xFFC3C7D6);

  /// White on primary and danger; ink on `live`, never white.
  static const onFill = Color(0xFFFFFFFF);
  static const onLive = Color(0xFF12141D);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
}

abstract final class AppRadius {
  static const tag = 6.0;
  static const small = 10.0;
  static const button = 14.0;
  static const card = 18.0;
  static const block = 20.0;
  static const pill = 999.0;
}

abstract final class AppSize {
  static const touch = 44.0;
  static const button = 52.0;
  static const input = 52.0;
}

/// Background and text of an initials avatar.
typedef AvatarTone = ({Color background, Color foreground});

const avatarTones = <AvatarTone>[
  (background: Color(0xFFDCE3FF), foreground: Color(0xFF2A3FD1)), // blue
  (background: Color(0xFFFFE8DF), foreground: Color(0xFF8A2E0B)), // orange
  (background: Color(0xFFD5F2E0), foreground: Color(0xFF0F5A2B)), // green
  (background: Color(0xFFF1DDFB), foreground: Color(0xFF6B2A8A)), // purple
  (background: Color(0xFFFFD8C7), foreground: Color(0xFF8A2E0B)), // peach
  (background: Color(0xFF12141D), foreground: Color(0xFFFFFFFF)), // ink
];

/// Stable across runs and platforms, unlike `String.hashCode` on the web.
AvatarTone avatarTone(String seed) {
  var hash = 0;
  for (final unit in seed.codeUnits) {
    hash = (hash * 31 + unit) & 0x3fffffff;
  }
  // The ink tone is for groups; people get one of the five colored tones.
  return avatarTones[hash % (avatarTones.length - 1)];
}

const _platformColors = {
  'zoom': Color(0xFF2D8CFF),
  'google meet': Color(0xFF00AC47),
  'microsoft teams': Color(0xFF6264A7),
  'teams': Color(0xFF6264A7),
  'discord': Color(0xFF5865F2),
  'youtube': Color(0xFFE62117),
};

Color platformColor(String platform) =>
    _platformColors[platform.toLowerCase()] ?? const Color(0xFF8A90A2);
