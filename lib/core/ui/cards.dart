import 'package:flutter/material.dart';

import 'tokens.dart';

/// Flat card: surface and a 1px border.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.l),
    this.onTap,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: color ?? c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: borderColor ?? c.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: c.textFaint),
            const SizedBox(height: AppSpace.m),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: c.textMuted),
            ),
            if (action != null)
              TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ),
      ),
    );
  }
}

/// "5/8" as a ring.
class SkillProgress extends StatelessWidget {
  final int done;
  final int total;
  final bool ring;

  const SkillProgress({
    super.key,
    required this.done,
    required this.total,
    this.ring = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = total == 0 ? 0.0 : done / total;
    if (!ring) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 8,
          color: c.primary,
          backgroundColor: c.primarySoftBorder,
          semanticsLabel: '$done of $total',
        ),
      );
    }
    return SizedBox.square(
      dimension: 52,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: value,
            strokeWidth: 6,
            color: c.primary,
            backgroundColor: c.primarySoftBorder,
          ),
          Center(
            child: Text(
              '$done/$total',
              textScaler: TextScaler.noScaling,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: c.onPrimarySoft),
            ),
          ),
        ],
      ),
    );
  }
}
