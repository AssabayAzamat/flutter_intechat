import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui/tokens.dart';
import 'ui/type.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme => _build(AppColors.light, Brightness.light);

  static ThemeData get darkTheme => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final text = AppType.textTheme(c.text, c.textMuted);

    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: color, width: width),
        );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    const minimum = Size(AppSize.touch, AppSize.touch);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      // Not the compact density Flutter picks on desktop and web: touch
      // targets stay 44px and primary buttons 52px everywhere.
      visualDensity: VisualDensity.standard,
      extensions: [c],
      scaffoldBackgroundColor: c.background,
      textTheme: text,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.primary,
        onPrimary: AppColors.onFill,
        primaryContainer: c.primarySoft,
        onPrimaryContainer: c.onPrimarySoft,
        secondary: c.primary,
        onSecondary: AppColors.onFill,
        secondaryContainer: c.primarySoft,
        onSecondaryContainer: c.onPrimarySoft,
        tertiary: c.live,
        onTertiary: AppColors.onLive,
        error: c.danger,
        onError: AppColors.onFill,
        surface: c.surface,
        onSurface: c.text,
        onSurfaceVariant: c.textMuted,
        surfaceContainer: c.background,
        surfaceContainerHighest: c.bubble,
        outline: c.border,
        outlineVariant: c.divider,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: c.divider)),
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minimum,
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: AppColors.onFill,
          elevation: 0,
          minimumSize: minimum,
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.text,
          side: BorderSide(color: c.border),
          minimumSize: minimum,
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.link,
          minimumSize: minimum,
          textStyle: text.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: AppColors.onFill,
        elevation: 4,
        extendedTextStyle: text.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        border: input(c.border),
        enabledBorder: input(c.border),
        focusedBorder: input(c.primary, 1.5),
        errorBorder: input(c.danger),
        focusedErrorBorder: input(c.danger, 1.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.l,
          vertical: 15,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: c.textMuted),
        labelStyle: text.bodyMedium?.copyWith(color: c.textMuted),
        errorStyle: text.bodySmall?.copyWith(color: c.dangerText),
        prefixIconColor: c.textMuted,
        suffixIconColor: c.textMuted,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: brightness == Brightness.light ? c.ink : c.primary,
        side: BorderSide(color: c.border),
        labelStyle: text.labelMedium,
        shape: const StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppType.body(11.5, weight: FontWeight.w600).copyWith(
            color: states.contains(WidgetState.selected) ? c.link : c.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected) ? c.link : c.textMuted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink2,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.onInk),
        shape: shape,
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.text, size: 22),
    );
  }
}

// Theme Notifier for theme persistence
class ThemeNotifier extends ChangeNotifier {
  // Stays dark until every screen is on the new tokens; light after that.
  bool _isDark = true;
  SharedPreferences? _prefs;

  bool get isDark => _isDark;

  ThemeNotifier() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    _prefs = await SharedPreferences.getInstance();
    _isDark = _prefs?.getBool('isDarkMode') ?? true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    await _prefs?.setBool('isDarkMode', _isDark);
    notifyListeners();
  }
}
