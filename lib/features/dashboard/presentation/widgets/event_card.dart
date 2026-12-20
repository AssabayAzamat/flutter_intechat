import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../conference/categories.dart';
import '../../../conference/models/conference_model.dart';

/// Compact event card with a Join button.
class DashboardEventCard extends StatelessWidget {
  final CommunityConference event;

  const DashboardEventCard({super.key, required this.event});

  Future<void> _join(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    if (event.meetingLink.isEmpty) return say('No meeting link available');
    try {
      final opened = await launchUrl(
        Uri.parse(event.meetingLink),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) say('Could not open meeting link');
    } catch (e) {
      say('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary = isDark ? const Color(0xFF92A4C9) : Colors.grey;
    final strong = theme.textTheme.titleMedium?.color;
    final color = categoryColor(event.category);
    final isCall = const [
      'zoom',
      'google meet',
      'microsoft teams',
    ].contains(event.platform.toLowerCase());

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2333) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            event.category.toUpperCase(),
                            style: TextStyle(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            event.platform,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: secondary, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      event.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: strong,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    DateFormat('MMM d').format(event.startTime),
                    style: TextStyle(
                      color: strong,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    DateFormat('h:mm a').format(event.startTime),
                    style: TextStyle(color: secondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => _join(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Join'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                isCall ? Icons.videocam : Icons.people,
                size: 16,
                color: secondary,
              ),
              const SizedBox(width: 4),
              Text(
                isCall ? 'Remote Only' : '${event.interestedUserIds.length}',
                style: TextStyle(color: secondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
