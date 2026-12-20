import '../../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/tokens.dart';
import '../../events/my_schedule_screen.dart';
import '../categories.dart';
import '../data/conference_service.dart';
import '../event_logic.dart';
import '../models/conference_model.dart';
import 'create_conference_screen.dart';
import 'widgets/conference_tile.dart';

/// The events of one tab, in the order people want them: what is next first,
/// and the most recent first among past ones.
List<CommunityConference> eventsFor(
  List<CommunityConference> all,
  EventPhase phase,
  String category,
  DateTime now,
) {
  final shown = [
    for (final event in all)
      if (phaseOf(event, now) == phase &&
          (category == 'All' || event.category == category))
        event,
  ]..sort((a, b) => a.startTime.compareTo(b.startTime));
  return phase == EventPhase.past ? shown.reversed.toList() : shown;
}

/// Events: upcoming, live and past, by category.
class ConferenceListScreen extends StatefulWidget {
  final String? initialCategory;

  const ConferenceListScreen({super.key, this.initialCategory});

  @override
  State<ConferenceListScreen> createState() => _ConferenceListScreenState();
}

class _ConferenceListScreenState extends State<ConferenceListScreen> {
  final _events = ConferenceService().getConferences();
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  late String _category = widget.initialCategory ?? 'All';
  var _phase = EventPhase.upcoming;

  void _host() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const CreateConferenceScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _host,
        icon: const Icon(LucideIcons.plus),
        label: Text(context.tr('Host event')),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<List<CommunityConference>>(
              stream: _events,
              builder: (context, snapshot) {
                final all = snapshot.data;
                final now = DateTime.now();
                final live = all == null
                    ? 0
                    : eventsFor(all, EventPhase.live, 'All', now).length;
                final mine = all == null
                    ? 0
                    : all
                          .where(
                            (e) =>
                                e.interestedUserIds.contains(_me) &&
                                phaseOf(e, now) != EventPhase.past,
                          )
                          .length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(context, mine, live),
                    Expanded(child: _body(context, snapshot, now)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int mine, int live) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (Navigator.canPop(context))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppIconButton(
                    icon: LucideIcons.chevronLeft,
                    label: context.tr('Back'),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(context.tr('Events'), style: text.headlineLarge),
                ),
              ),
              AppButton(
                label: 'My schedule · $mine',
                kind: AppButtonKind.soft,
                icon: LucideIcons.star,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyScheduleScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedTabs<EventPhase>(
            selected: _phase,
            onChanged: (value) => setState(() => _phase = value),
            options: [
              (EventPhase.upcoming, 'Upcoming'),
              (EventPhase.live, live > 0 ? 'Live · $live' : 'Live'),
              (EventPhase.past, 'Past'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AsyncSnapshot<List<CommunityConference>> snapshot,
    DateTime now,
  ) {
    if (snapshot.hasError) {
      return const EmptyState(
        icon: LucideIcons.circleAlert,
        message: 'Could not load events',
      );
    }
    final all = snapshot.data;
    if (all == null) return const Center(child: CircularProgressIndicator());

    final shown = eventsFor(all, _phase, _category, now);
    return Column(
      children: [
        SizedBox(
          height: AppSize.touch + 12,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            children: [
              for (final category in ['All', ...conferenceCategories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppChip(
                    label: category,
                    selected: _category == category,
                    dot: category == 'All'
                        ? context.colors.ink
                        : categoryColor(category),
                    onTap: () => setState(() => _category = category),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? EmptyState(
                  icon: LucideIcons.calendarX,
                  message: switch (_phase) {
                    EventPhase.upcoming => 'No upcoming events here yet',
                    EventPhase.live => 'Nothing is live right now',
                    EventPhase.past => 'No past events',
                  },
                  action: _phase == EventPhase.upcoming
                      ? 'Host an event'
                      : null,
                  onAction: _host,
                )
              : ListView.separated(
                  // Room for the floating button.
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => ConferenceTile(event: shown[i]),
                ),
        ),
      ],
    );
  }
}
