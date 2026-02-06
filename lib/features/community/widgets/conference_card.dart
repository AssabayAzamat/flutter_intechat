import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/community_conference.dart';
import '../data/conference_service.dart';

class ConferenceCard extends StatelessWidget {
  final CommunityConference conference;

  const ConferenceCard({super.key, required this.conference});

  Future<void> _launchMeetingUrl(BuildContext context) async {
    final url = Uri.parse(conference.meetingLink);
    // Deep linking logic could go here (e.g., checking platform scheme)
    // For now, launch URL
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch ${conference.meetingLink}')),
        );
      }
    }
  }

  Future<void> _addToCalendar(BuildContext context) async {
    // Simple google calendar link for now
    final startTime =
        conference.startTime
            .toUtc()
            .toIso8601String()
            .replaceAll(RegExp(r'[:-]'), '')
            .split('.')[0] +
        'Z';
    final endTime =
        conference.startTime
            .add(const Duration(hours: 2))
            .toUtc()
            .toIso8601String()
            .replaceAll(RegExp(r'[:-]'), '')
            .split('.')[0] +
        'Z';

    final googleCalendarUrl = Uri.parse(
      'https://www.google.com/calendar/render?action=TEMPLATE&text=${Uri.encodeComponent(conference.title)}&dates=$startTime/$endTime&details=${Uri.encodeComponent(conference.description)}&location=${Uri.encodeComponent(conference.meetingLink)}&sf=true&output=xml',
    );

    if (!await launchUrl(
      googleCalendarUrl,
      mode: LaunchMode.externalApplication,
    )) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open calendar')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isInterested = conference.interestedUserIds.contains(currentUserId);
    final theme = Theme.of(context);

    // Platform Color/Icon based on platform string
    Color platformColor = const Color(0xFF2196F3);
    IconData platformIcon = Icons.video_camera_front;

    final platformLower = conference.platform.toLowerCase();
    if (platformLower.contains('zoom')) {
      platformColor = const Color(0xFF2D8CFF);
    } else if (platformLower.contains('meet')) {
      // Google Meet
      platformColor = const Color(0xFF00AC47);
    } else if (platformLower.contains('teams')) {
      platformColor = const Color(0xFF6264A7);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Gradient
          Container(
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  platformColor.withOpacity(0.8),
                  platformColor.withOpacity(0.4),
                  const Color(0xFF1A2332),
                ],
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Platform Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(platformIcon, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            conference.platform,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (conference.isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.4),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, color: Colors.white, size: 8),
                            SizedBox(width: 4),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                // Host info on top image? Maybe not needed if simple gradient
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conference.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat(
                        'MMM d, yyyy • h:mm a',
                      ).format(conference.startTime),
                      style: TextStyle(color: Colors.grey[400], fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.person, size: 14, color: Colors.grey[400]),
                    const SizedBox(width: 6),
                    Text(
                      'Hosted by ${conference.hostName}',
                      style: TextStyle(color: Colors.grey[400], fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  conference.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                ),
                const SizedBox(height: 16),

                // interested count
                Row(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 14,
                      color: Colors.blue[400],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${conference.interestedUserIds.length} interested',
                      style: TextStyle(color: Colors.blue[400], fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _addToCalendar(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey[700]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Add to Calendar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: conference.isLive || conference.isUpcoming
                            ? () => _launchMeetingUrl(context)
                            : null, // Disable if past? Or allow watching recording?
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Join Now'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Interest button (TextButton or IconButton?)
                Align(
                  alignment: Alignment.center,
                  child: TextButton.icon(
                    onPressed: () =>
                        ConferenceService().toggleInterest(conference.id),
                    icon: Icon(
                      isInterested ? Icons.star : Icons.star_border,
                      color: isInterested ? Colors.amber : Colors.grey,
                    ),
                    label: Text(
                      isInterested ? 'Interested' : 'Remind Me',
                      style: TextStyle(
                        color: isInterested ? Colors.amber : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
