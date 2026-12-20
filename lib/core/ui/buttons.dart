import 'package:flutter/material.dart';

import 'tokens.dart';

enum AppButtonKind { primary, soft, outline, ghost, danger, live, ink }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final IconData? icon;

  /// A leading widget that is not an icon, such as the Google logo.
  final Widget? leading;
  final bool loading;

  /// Full width and 52 high: the main action of a mobile screen.
  final bool expand;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, foreground, border) = switch (kind) {
      AppButtonKind.primary => (c.primary, AppColors.onFill, null),
      AppButtonKind.soft => (c.primarySoft, c.onPrimarySoft, null),
      AppButtonKind.outline => (c.surface, c.text, c.border),
      AppButtonKind.ghost => (Colors.transparent, c.link, null),
      AppButtonKind.danger => (c.danger, AppColors.onFill, null),
      AppButtonKind.live => (c.live, AppColors.onLive, null),
      // Black on the light theme; the dark theme's ground is already black.
      AppButtonKind.ink => (
        Theme.of(context).brightness == Brightness.dark ? c.ink2 : c.ink,
        AppColors.onInk,
        null,
      ),
    };
    final disabled = onPressed == null && !loading;

    final style = FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: disabled ? c.primarySoftBorder : background,
      disabledForegroundColor: disabled
          ? (Theme.of(context).brightness == Brightness.dark
                ? c.textMuted
                : const Color(0xFF3A4A9E))
          : foreground,
      side: border == null ? null : BorderSide(color: border),
      minimumSize: expand
          ? const Size(double.infinity, AppSize.button)
          : const Size(AppSize.touch, AppSize.touch),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
    );

    final Widget? mark = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : leading ?? (icon == null ? null : Icon(icon, size: 18));

    return FilledButton(
      style: style,
      onPressed: loading ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (mark != null) ...[mark, const SizedBox(width: AppSpace.s)],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

/// The square icon button of app bars and headers: 44x44 and always labelled.
class AppIconButton extends StatelessWidget {
  final IconData icon;

  /// Spoken by screen readers and shown on hover.
  final String label;
  final VoidCallback? onPressed;

  /// Orange dot: something new.
  final bool dot;
  final bool filled;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.dot = false,
    this.filled = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      children: [
        IconButton(
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: filled ? c.bubble : Colors.transparent,
            foregroundColor: c.text,
            fixedSize: const Size.square(AppSize.touch),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
          ),
          icon: Icon(icon, size: 21),
        ),
        if (dot)
          Positioned(
            right: 9,
            top: 9,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: c.live,
                shape: BoxShape.circle,
                border: Border.all(color: c.bubble, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}
