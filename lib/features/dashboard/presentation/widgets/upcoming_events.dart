import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../conference/data/conference_service.dart';
import '../../../events/my_schedule_screen.dart';
import 'event_card.dart';
import 'section_header.dart';

/// The next two events the user marked.
class UpcomingEvents extends StatefulWidget {
  const UpcomingEvents({super.key});

  @override
  State<UpcomingEvents> createState() => _UpcomingEventsState();
}

class _UpcomingEventsState extends State<UpcomingEvents> {
  final _events = ConferenceService().getUserInterestedUpcomingEvents(
    FirebaseAuth.instance.currentUser!.uid,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionHeader(
          title: 'Upcoming Events',
          action: 'Calendar',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MyScheduleScreen()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StreamBuilder(
            stream: _events,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _notice(Icons.error_outline, 'Error loading events');
              }
              final events = snapshot.data;
              if (events == null) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (events.isEmpty) {
                return _notice(
                  Icons.event_busy,
                  'No interested events upcoming',
                  'Browse Events to mark your interest',
                );
              }
              return Column(
                children: [
                  for (final event in events)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DashboardEventCard(event: event),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _notice(IconData icon, String title, [String? subtitle]) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF1A2332)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.textTheme.bodySmall?.color),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
