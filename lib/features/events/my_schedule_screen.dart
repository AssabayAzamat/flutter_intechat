import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../conference/categories.dart';
import '../conference/data/conference_service.dart';
import '../conference/event_logic.dart';
import '../conference/models/conference_model.dart';
import '../conference/presentation/event_detail_screen.dart';

/// The events of [events] that start on [day].
List<CommunityConference> onDay(
  List<CommunityConference> events,
  DateTime day,
) => [
  for (final event in events)
    if (event.startTime.year == day.year &&
        event.startTime.month == day.month &&
        event.startTime.day == day.day)
      event,
];

/// The user's starred events: a week strip and a timeline by day.
class MyScheduleScreen extends StatefulWidget {
  const MyScheduleScreen({super.key});

  @override
  State<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends State<MyScheduleScreen> {
  final _events = ConferenceService().getUserInterestedUpcomingEvents(
    FirebaseAuth.instance.currentUser!.uid,
    limit: 50,
  );

  /// A day picked in the strip: only that day is listed.
  DateTime? _picked;

  void _browse() => Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        title: Text(
          'My schedule',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      body: StreamBuilder<List<CommunityConference>>(
        stream: _events,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const EmptyState(
              icon: LucideIcons.circleAlert,
              message: 'Could not load your schedule',
            );
          }
          final events = snapshot.data;
          if (events == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _content(context, events),
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, List<CommunityConference> events) {
    final now = DateTime.now();
    final week = weekFrom(now);
    final shown = _picked == null ? events : onDay(events, _picked!);

    // Group by day, keeping the order of the query (soonest first).
    final days = <DateTime>[];
    for (final event in shown) {
      final day = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );
      if (!days.contains(day)) days.add(day);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        _WeekStrip(
          days: week,
          today: week.first,
          picked: _picked,
          hasEvents: (day) => onDay(events, day).isNotEmpty,
          onPick: (day) =>
              setState(() => _picked = _picked == day ? null : day),
        ),
        const SizedBox(height: 20),
        if (events.isEmpty)
          _Dashed(
            child: Column(
              children: [
                Icon(
                  LucideIcons.star,
                  size: 28,
                  color: context.colors.textFaint,
                ),
                const SizedBox(height: 10),
                Text(
                  'Star any event to add it here.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                TextButton(
                  onPressed: _browse,
                  child: const Text('Browse events'),
                ),
              ],
            ),
          )
        else if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Nothing planned for ${DateFormat('EEEE').format(_picked!)}.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final day in days) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: SectionLabel(DateFormat('EEEE, MMM d').format(day)),
            ),
            for (final event in onDay(shown, day))
              _TimelineRow(event: event, next: identical(event, shown.first)),
          ],
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  final List<DateTime> days;
  final DateTime today;
  final DateTime? picked;
  final bool Function(DateTime) hasEvents;
  final ValueChanged<DateTime> onPick;

  const _WeekStrip({
    required this.days,
    required this.today,
    required this.picked,
    required this.hasEvents,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              button: true,
              label:
                  '${DateFormat('EEEE d MMMM').format(day)}'
                  '${hasEvents(day) ? ', has events' : ''}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => onPick(day),
                borderRadius: BorderRadius.circular(AppRadius.button),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      Text(
                        DateFormat('E').format(day).toUpperCase(),
                        textScaler: TextScaler.noScaling,
                        style: AppType.overline.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: day == today ? c.ink : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          border: picked == day
                              ? Border.all(color: c.primary, width: 2)
                              : null,
                        ),
                        child: Text(
                          '${day.day}',
                          textScaler: TextScaler.noScaling,
                          style: AppType.body(15, weight: FontWeight.w700)
                              .copyWith(
                                color: day == today ? AppColors.onInk : c.text,
                              ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: hasEvents(day)
                              ? c.primary
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final CommunityConference event;
  final bool next;

  const _TimelineRow({required this.event, required this.next});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = categoryColor(event.category);
    final foreground = next ? AppColors.onFill : c.text;
    final muted = next ? AppColors.onFill.withValues(alpha: 0.85) : c.textMuted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                DateFormat('HH:mm').format(event.startTime),
                style: AppType.mono(
                  13,
                  weight: FontWeight.w600,
                ).copyWith(color: c.textMuted),
              ),
            ),
          ),
          Expanded(
            child: Material(
              color: next ? c.primary : accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.button),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventDetailScreen(event: event),
                  ),
                ),
                child: Container(
                  decoration: next
                      ? null
                      : BoxDecoration(
                          border: Border(
                            left: BorderSide(color: accent, width: 4),
                          ),
                        ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: AppType.heading(
                          15,
                          height: 1.3,
                        ).copyWith(color: foreground),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${event.category} · ${event.platform}',
                        style: AppType.body(12.5).copyWith(color: muted),
                      ),
                      if (next) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            'Starts ${relativeStart(event.startTime, DateTime.now())}',
                            style: AppType.body(
                              12,
                              weight: FontWeight.w600,
                            ).copyWith(color: AppColors.onFill),
                          ),
                        ),
                      ],
                    ],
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

/// A box with a dashed outline, for "nothing here yet".
class _Dashed extends StatelessWidget {
  final Widget child;

  const _Dashed({required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashPainter(context.colors.primarySoftBorder),
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;

  _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppRadius.card),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 7, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
