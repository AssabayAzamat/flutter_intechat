import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/events.dart';
import '../../categories.dart';
import '../../data/conference_service.dart';
import '../../event_logic.dart';
import '../../models/conference_model.dart';
import '../event_detail_screen.dart';

/// An event as a card: opens the details, and the star adds it to the
/// user's schedule.
class ConferenceTile extends StatelessWidget {
  final CommunityConference event;

  /// Overrides opening the details, e.g. to keep a desktop layout.
  final VoidCallback? onTap;

  const ConferenceTile({super.key, required this.event, this.onTap});

  Future<void> _star(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ConferenceService().toggleInterest(event.id);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update your schedule: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    return EventCard(
      title: event.title,
      category: event.category,
      categoryColor: categoryColor(event.category),
      platform: event.platform,
      startTime: event.startTime,
      meta: eventMeta(event),
      starred: event.interestedUserIds.contains(me),
      live: phaseOf(event, DateTime.now()) == EventPhase.live,
      onTap:
          onTap ??
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
          ),
      onStar: () => _star(context),
    );
  }
}
