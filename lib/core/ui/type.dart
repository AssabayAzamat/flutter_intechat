import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Space Grotesk for headings, Inter for the interface, JetBrains Mono for
/// code, tags and usernames. Tests turn web fonts off to stay offline.
abstract final class AppType {
  static bool useWebFonts = true;

  static TextStyle heading(double size, {double height = 1.2}) {
    final base = TextStyle(
      fontSize: size,
      height: height,
      fontWeight: FontWeight.w700,
    );
    return useWebFonts ? GoogleFonts.spaceGrotesk(textStyle: base) : base;
  }

  static TextStyle body(
    double size, {
    double height = 1.4,
    FontWeight weight = FontWeight.w400,
  }) {
    final base = TextStyle(fontSize: size, height: height, fontWeight: weight);
    return useWebFonts ? GoogleFonts.inter(textStyle: base) : base;
  }

  static TextStyle mono(
    double size, {
    double height = 1.55,
    FontWeight weight = FontWeight.w400,
  }) {
    final base = TextStyle(
      fontSize: size,
      height: height,
      fontWeight: weight,
      fontFamily: 'monospace',
    );
    return useWebFonts ? GoogleFonts.jetBrainsMono(textStyle: base) : base;
  }

  /// Section labels: "CHANNELS", "NEW", "SKILL ADVISOR".
  static TextStyle get overline =>
      body(11.5, weight: FontWeight.w700).copyWith(letterSpacing: 0.8);

  static TextTheme textTheme(Color text, Color muted) => TextTheme(
    displayLarge: heading(30, height: 1.1),
    headlineLarge: heading(28),
    headlineMedium: heading(24),
    titleLarge: heading(20),
    titleMedium: heading(17),
    titleSmall: body(15, weight: FontWeight.w600),
    bodyLarge: body(15, height: 1.5),
    bodyMedium: body(14, height: 1.5),
    bodySmall: body(13).copyWith(color: muted),
    labelLarge: body(15, weight: FontWeight.w600),
    labelMedium: body(13, weight: FontWeight.w600),
    labelSmall: overline,
  ).apply(bodyColor: text, displayColor: text);
}
