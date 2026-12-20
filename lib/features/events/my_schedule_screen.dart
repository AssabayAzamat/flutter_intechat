import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../conference/data/conference_service.dart';
import '../conference/presentation/widgets/conference_card.dart';

/// The user's upcoming events grouped by day. Each card can be added to
/// Google Calendar.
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My schedule')),
      body: StreamBuilder(
        stream: _events,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final events = snapshot.data;
          if (events == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (events.isEmpty) {
            return const Center(
              child: Text('Mark events you are interested in to see them here'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              final day = DateFormat('EEEE, MMM d').format(event.startTime);
              final newDay =
                  index == 0 ||
                  !DateUtils.isSameDay(
                    events[index - 1].startTime,
                    event.startTime,
                  );
              return Column(
                key: ValueKey(event.id),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (newDay)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        day,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ConferenceCard(conference: event),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
