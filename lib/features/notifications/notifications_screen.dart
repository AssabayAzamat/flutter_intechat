import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../channels/data/channel_service.dart';
import '../channels/presentation/channel_chat_screen.dart';
import '../chat/chat_screen.dart';
import '../chat/data/message_service.dart';
import '../conference/data/conference_service.dart';
import '../events/my_schedule_screen.dart';

/// What needs attention now: unread chats and channels, and events within a
/// week. Built from live data, so there is nothing to mark as seen.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _userId = FirebaseAuth.instance.currentUser!.uid;
  late final _chats = MessageService().getUserChatsStream();
  late final _channels = ChannelService().getUserChannels(_userId);
  late final _reads = ChannelService().readTimes(_userId);
  late final _events = ConferenceService().getUserInterestedUpcomingEvents(
    _userId,
    limit: 10,
  );

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder(
        stream: _chats,
        builder: (context, chats) => StreamBuilder(
          stream: _channels,
          builder: (context, channels) => StreamBuilder(
            stream: _reads,
            builder: (context, reads) => StreamBuilder(
              stream: _events,
              builder: (context, events) {
                if (!chats.hasData || !channels.hasData || !reads.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final soon = DateTime.now().add(const Duration(days: 7));
                final items = <Widget>[
                  for (final chat in chats.data!)
                    if (chat.unreadCount > 0 && !chat.isMuted)
                      ListTile(
                        leading: const Icon(Icons.chat_bubble),
                        title: Text(chat.name),
                        subtitle: Text(
                          '${chat.unreadCount} new · ${chat.lastMessage}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _open(
                          ChatScreen(
                            chatId: chat.id,
                            otherUserId: chat.otherUserId,
                            otherUserName: chat.name,
                            otherUserPhotoUrl: chat.avatarUrl,
                          ),
                        ),
                      ),
                  for (final channel in channels.data!)
                    if (channel.hasUnread(_userId, reads.data![channel.id]))
                      ListTile(
                        leading: Text(
                          channel.iconEmoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                        title: Text(channel.displayName),
                        subtitle: Text(
                          channel.lastMessageText ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _open(ChannelChatScreen(channel: channel)),
                      ),
                  for (final event in events.data ?? const [])
                    if (event.startTime.isBefore(soon))
                      ListTile(
                        leading: const Icon(Icons.event),
                        title: Text(event.title),
                        subtitle: Text(
                          DateFormat('MMM d, HH:mm').format(event.startTime),
                        ),
                        onTap: () => _open(const MyScheduleScreen()),
                      ),
                ];
                return items.isEmpty
                    ? const Center(child: Text('You are all caught up'))
                    : ListView(children: items);
              },
            ),
          ),
        ),
      ),
    );
  }
}
