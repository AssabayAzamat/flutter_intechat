import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'avatar.dart';
import 'buttons.dart';
import 'cards.dart';
import 'tokens.dart';
import 'type.dart';

/// "● LIVE": text as well as color, pulsing unless animations are off.
class LiveBadge extends StatefulWidget {
  final String label;

  const LiveBadge({super.key, this.label = 'LIVE'});

  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppType.body(
      11,
      height: 1.2,
      weight: FontWeight.w700,
    ).copyWith(color: AppColors.onLive, letterSpacing: 0.9);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.live,
        borderRadius: BorderRadius.circular(AppRadius.tag + 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(begin: 1.0, end: 0.3).animate(_pulse),
            child: Text('● ', style: style),
          ),
          Text(widget.label, style: style),
        ],
      ),
    );
  }
}

/// The dark block announcing something that is on right now.
class LiveBanner extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? meta;
  final List<({String name, String seed, String photoUrl})> people;
  final int extra;
  final String action;
  final VoidCallback onJoin;
  final VoidCallback? onTap;

  const LiveBanner({
    super.key,
    required this.title,
    required this.onJoin,
    this.eyebrow,
    this.meta,
    this.people = const [],
    this.extra = 0,
    this.action = 'Join',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final muted = AppType.body(13).copyWith(color: AppColors.onInkMuted);
    return Material(
      color: c.ink,
      borderRadius: BorderRadius.circular(AppRadius.block),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.block),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const LiveBadge(),
                  if (eyebrow != null) Text(eyebrow!, style: muted),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              Text(
                title,
                style: AppType.heading(
                  19,
                  height: 1.3,
                ).copyWith(color: AppColors.onInk),
              ),
              if (meta != null) ...[
                const SizedBox(height: 6),
                Text(meta!, style: muted),
              ],
              const SizedBox(height: AppSpace.l),
              // Wraps under the avatars when the button does not fit beside.
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.m,
                  runSpacing: AppSpace.m,
                  children: [
                    StackedAvatars(
                      people: people,
                      extra: extra,
                      size: 32,
                      ringColor: c.ink,
                    ),
                    AppButton(
                      label: action,
                      kind: AppButtonKind.live,
                      onPressed: onJoin,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// MON / DAY. Ink when the event is starred.
class EventDateBlock extends StatelessWidget {
  final DateTime date;
  final bool starred;

  const EventDateBlock({super.key, required this.date, this.starred = false});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = starred ? AppColors.onInk : c.text;
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: starred ? c.ink : c.background,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            DateFormat('MMM').format(date).toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: AppType.overline.copyWith(color: foreground),
          ),
          Text(
            DateFormat('dd').format(date),
            textScaler: TextScaler.noScaling,
            style: AppType.heading(22).copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class EventCard extends StatelessWidget {
  final String title;
  final String category;
  final Color categoryColor;
  final String platform;
  final DateTime startTime;
  final String meta;
  final bool starred;
  final bool live;
  final VoidCallback? onTap;
  final VoidCallback? onStar;

  const EventCard({
    super.key,
    required this.title,
    required this.category,
    required this.categoryColor,
    required this.platform,
    required this.startTime,
    required this.meta,
    this.starred = false,
    this.live = false,
    this.onTap,
    this.onStar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final muted = AppType.body(
      12.5,
      weight: FontWeight.w600,
    ).copyWith(color: c.textMuted);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EventDateBlock(date: startTime, starred: starred),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (live) const LiveBadge(),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: categoryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text('$category  ·  $platform', style: muted),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.heading(16, height: 1.3),
                ),
                const SizedBox(height: 6),
                Text(
                  meta,
                  style: AppType.body(12.5).copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          if (onStar != null)
            IconButton(
              tooltip: starred ? 'Remove from my schedule' : "I'm going",
              onPressed: onStar,
              icon: Icon(
                starred ? Icons.star_rounded : LucideIcons.star,
                color: starred ? c.starStroke : c.textFaint,
              ),
            ),
        ],
      ),
    );
  }
}
