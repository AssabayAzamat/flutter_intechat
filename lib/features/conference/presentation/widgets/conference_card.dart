import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/conference_model.dart';
import '../../data/conference_service.dart';
import '../create_conference_screen.dart';

class ConferenceCard extends StatefulWidget {
  final CommunityConference conference;

  const ConferenceCard({super.key, required this.conference});

  @override
  State<ConferenceCard> createState() => _ConferenceCardState();
}

class _ConferenceCardState extends State<ConferenceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.conference.isLive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _launchMeetingUrl(BuildContext context) async {
    final url = Uri.parse(widget.conference.meetingLink);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not launch ${widget.conference.meetingLink}'),
          ),
        );
      }
    }
  }

  Future<void> _addToCalendar(BuildContext context) async {
    final startTime =
        widget.conference.startTime
            .toUtc()
            .toIso8601String()
            .replaceAll(RegExp(r'[:-]'), '')
            .split('.')[0] +
        'Z';
    final endTime =
        widget.conference.startTime
            .add(const Duration(hours: 2))
            .toUtc()
            .toIso8601String()
            .replaceAll(RegExp(r'[:-]'), '')
            .split('.')[0] +
        'Z';

    final googleCalendarUrl = Uri.parse(
      'https://www.google.com/calendar/render?action=TEMPLATE&text=${Uri.encodeComponent(widget.conference.title)}&dates=$startTime/$endTime&details=${Uri.encodeComponent(widget.conference.description)}&location=${Uri.encodeComponent(widget.conference.meetingLink)}&sf=true&output=xml',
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

  Future<void> _deleteConference(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Delete Conference',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this conference? This action cannot be undone.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await ConferenceService().deleteConference(widget.conference.id);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Conference deleted')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting conference: $e')),
          );
        }
      }
    }
  }

  void _editConference(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CreateConferenceScreen(conference: widget.conference),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isInterested = widget.conference.interestedUserIds.contains(
      currentUserId,
    );
    // Removed unused theme variable

    Color platformColor = const Color(0xFF2196F3);
    IconData platformIcon = Icons.video_camera_front;

    final platformLower = widget.conference.platform.toLowerCase();
    if (platformLower.contains('zoom')) {
      platformColor = const Color(0xFF2D8CFF);
    } else if (platformLower.contains('meet')) {
      platformColor = const Color(0xFF00AC47);
    } else if (platformLower.contains('teams')) {
      platformColor = const Color(0xFF6264A7);
    }

    final card = Container(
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
                            widget.conference.platform,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        if (widget.conference.isLive)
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
                                Icon(
                                  Icons.circle,
                                  color: Colors.white,
                                  size: 8,
                                ),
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
                        // Show edit/delete for owners
                        if (currentUserId == widget.conference.hostId) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 18,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _editConference(context),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                              size: 18,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _deleteConference(context),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.conference.title,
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
                      ).format(widget.conference.startTime),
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
                      'Hosted by ${widget.conference.hostName}',
                      style: TextStyle(color: Colors.grey[400], fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.conference.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                ),
                const SizedBox(height: 16),

                // Social proof avatars
                if (widget.conference.interestedUserIds.isNotEmpty)
                  Row(
                    children: [
                      ...widget.conference.interestedUserIds.take(3).map((
                        userId,
                      ) {
                        return Align(
                          widthFactor: 0.7,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.blue,
                            child: Text(
                              userId.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        );
                      }),
                      if (widget.conference.interestedUserIds.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text(
                            '+${widget.conference.interestedUserIds.length - 3}',
                            style: TextStyle(
                              color: Colors.blue[400],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.people_outline,
                        size: 14,
                        color: Colors.blue[400],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.conference.interestedUserIds.length} interested',
                        style: TextStyle(color: Colors.blue[400], fontSize: 12),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 14,
                        color: Colors.blue[400],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Be the first to show interest!',
                        style: TextStyle(color: Colors.blue[400], fontSize: 12),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),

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
                        onPressed:
                            widget.conference.isLive ||
                                widget.conference.isUpcoming
                            ? () => _launchMeetingUrl(context)
                            : null,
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
                Align(
                  alignment: Alignment.center,
                  child: TextButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      ConferenceService().toggleInterest(widget.conference.id);
                    },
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

    // Wrap with pulsing animation if LIVE
    if (widget.conference.isLive) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.red.withOpacity(
                  0.6 + (_pulseAnimation.value - 1) * 4,
                ),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3 * _pulseAnimation.value),
                  blurRadius: 12 * _pulseAnimation.value,
                  spreadRadius: 2 * _pulseAnimation.value,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: child,
            ),
          );
        },
        child: card,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: card,
    );
  }
}
