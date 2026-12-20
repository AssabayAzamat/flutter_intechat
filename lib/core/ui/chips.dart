import 'package:flutter/material.dart';

import 'tokens.dart';
import 'type.dart';

/// Filter chip. Selected is an ink pill (primary on the dark theme). Pass
/// [dot] for a category.
class AppChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? dot;

  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.dot,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = selected ? (dark ? c.primary : c.ink) : c.surface;
    final text = selected ? AppColors.onFill : c.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        // The pill is smaller than the 44px area that reacts to a tap.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: selected ? fill : c.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dot != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.onFill : dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppType.body(
                      13,
                      weight: FontWeight.w600,
                    ).copyWith(color: text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A technology tag in mono.
class AppTag extends StatelessWidget {
  final String label;
  final VoidCallback? onRemove;

  const AppTag(this.label, {super.key, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppType.mono(
      12,
      height: 1.3,
      weight: FontWeight.w500,
    ).copyWith(color: c.onPrimarySoft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: style),
          if (onRemove != null)
            Semantics(
              button: true,
              label: 'Remove $label',
              child: InkWell(
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text('×', style: style),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Unread count.
class CountPill extends StatelessWidget {
  final int count;

  const CountPill(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: context.colors.primary,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      // Shrink-wraps: an `alignment` here would stretch the pill to its parent.
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: AppType.body(
          11.5,
          weight: FontWeight.w700,
        ).copyWith(color: AppColors.onFill),
      ),
    );
  }
}

/// Uppercase section label.
class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: AppType.overline.copyWith(color: context.colors.textMuted),
      ),
    );
  }
}

/// "Upcoming | Live · 1 | Past": one of a few views, as a pill track.
class SegmentedTabs<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  const SegmentedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bubble,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: InkWell(
                  onTap: () => onChanged(value),
                  borderRadius: BorderRadius.circular(AppRadius.small + 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: value == selected ? c.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.small + 2),
                      border: value == selected
                          ? Border.all(color: c.border)
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.body(13.5, weight: FontWeight.w600)
                          .copyWith(
                            color: value == selected ? c.text : c.textMuted,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
