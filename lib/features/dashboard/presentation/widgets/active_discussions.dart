import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../channels/data/channel_service.dart';
import '../../../channels/models/channel_model.dart';
import '../../../channels/presentation/channel_chat_screen.dart';
import '../../../channels/presentation/channel_discovery_screen.dart';
import 'section_header.dart';

/// The first two joined channels, with an unread dot.
class ActiveDiscussions extends StatefulWidget {
  const ActiveDiscussions({super.key});

  @override
  State<ActiveDiscussions> createState() => _ActiveDiscussionsState();
}

class _ActiveDiscussionsState extends State<ActiveDiscussions> {
  final _userId = FirebaseAuth.instance.currentUser!.uid;
  late final _channels = ChannelService().getUserChannels(_userId);
  late final _reads = ChannelService().readTimes(_userId);

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionHeader(
          title: 'Active Discussions',
          action: 'See All',
          onAction: () => _open(const ChannelDiscoveryScreen()),
        ),
        StreamBuilder(
          stream: _channels,
          builder: (context, snapshot) {
            final channels = snapshot.data;
            if (channels == null) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (channels.isEmpty) return _empty();
            return StreamBuilder(
              stream: _reads,
              builder: (context, reads) => Column(
                children: [
                  for (final channel in channels.take(2))
                    _tile(
                      channel,
                      unread:
                          reads.hasData &&
                          channel.hasUnread(_userId, reads.data![channel.id]),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _empty() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
    child: Center(
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[600]),
          const SizedBox(height: 12),
          Text(
            'No active discussions yet',
            style: TextStyle(color: Colors.grey[500], fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => _open(const ChannelDiscoveryScreen()),
            icon: const Icon(Icons.explore),
            label: const Text('Browse Channels'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF2196F3),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tile(Channel channel, {required bool unread}) {
    final theme = Theme.of(context);
    final secondary = theme.brightness == Brightness.dark
        ? const Color(0xFF92A4C9)
        : Colors.grey;
    final last = channel.lastMessageTime;

    return InkWell(
      onTap: () => _open(ChannelChatScreen(channel: channel)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: channel.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  channel.iconEmoji,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.displayName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  Text(
                    channel.lastMessageText ?? 'No messages yet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: secondary, fontSize: 14),
                  ),
                  Text(
                    '${channel.memberCount} members',
                    style: TextStyle(color: secondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (last != null)
                  Text(
                    _ago(last),
                    style: TextStyle(color: secondary, fontSize: 12),
                  ),
                if (unread)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      size: 12,
                      color: Color(0xFF2196F3),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _ago(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${time.month}/${time.day}';
  }
}
