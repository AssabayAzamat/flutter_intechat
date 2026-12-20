import '../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../channels/data/channel_service.dart';
import '../channels/models/channel_model.dart';
import '../channels/presentation/channel_chat_screen.dart';
import '../chat/chat_screen.dart';
import '../chat/data/message_service.dart';
import '../chat/models/chat_model.dart';
import '../conference/data/conference_service.dart';
import '../conference/event_logic.dart';
import '../conference/models/conference_model.dart';
import '../conference/presentation/event_detail_screen.dart';

/// "now", "5m", "3h", "2d": the age of something that happened.
String ago(DateTime time, DateTime now) {
  final span = now.difference(time);
  if (span.inMinutes < 1) return 'now';
  if (span.inMinutes < 60) return '${span.inMinutes}m';
  if (span.inHours < 24) return '${span.inHours}h';
  return '${span.inDays}d';
}

/// What needs attention now: unread chats and channels, and events within a
/// week. It is built from live data, so "read" means actually read.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _userId = FirebaseAuth.instance.currentUser!.uid;
  final _messages = MessageService();
  final _channelService = ChannelService();
  late final _chats = _messages.getUserChatsStream();
  late final _channels = _channelService.getUserChannels(_userId);
  late final _reads = _channelService.readTimes(_userId);
  late final _events = ConferenceService().getUserInterestedUpcomingEvents(
    _userId,
    limit: 10,
  );
  bool _marking = false;

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _markAll(List<ChatPreview> chats, List<Channel> channels) async {
    setState(() => _marking = true);
    try {
      await Future.wait([
        for (final chat in chats) _messages.markRead(chat.id),
        for (final channel in channels) _channelService.markRead(channel.id),
      ]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not mark as read: $e')));
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surface,
      body: StreamBuilder(
        stream: _chats,
        builder: (context, chats) => StreamBuilder(
          stream: _channels,
          builder: (context, channels) => StreamBuilder(
            stream: _reads,
            builder: (context, reads) => StreamBuilder(
              stream: _events,
              builder: (context, events) {
                final ready =
                    chats.hasData && channels.hasData && reads.hasData;
                final now = DateTime.now();
                final unreadChats = [
                  for (final chat in chats.data ?? <ChatPreview>[])
                    if (chat.unreadCount > 0 && !chat.isMuted) chat,
                ];
                final unreadChannels = [
                  for (final channel in channels.data ?? <Channel>[])
                    if (channel.hasUnread(_userId, reads.data?[channel.id]))
                      channel,
                ];
                final soon = [
                  for (final event in events.data ?? <CommunityConference>[])
                    if (event.startTime.isBefore(
                      now.add(const Duration(days: 7)),
                    ))
                      event,
                ];
                return _page(
                  context,
                  ready: ready,
                  unreadChats: unreadChats,
                  unreadChannels: unreadChannels,
                  soon: soon,
                  now: now,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context, {
    required bool ready,
    required List<ChatPreview> unreadChats,
    required List<Channel> unreadChannels,
    required List<CommunityConference> soon,
    required DateTime now,
  }) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final hasNew = unreadChats.isNotEmpty || unreadChannels.isNotEmpty;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    AppIconButton(
                      icon: LucideIcons.chevronLeft,
                      label: context.tr('Back'),
                      filled: false,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          context.tr('Notifications'),
                          style: text.titleLarge,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: hasNew && !_marking
                          ? () => _markAll(unreadChats, unreadChannels)
                          : null,
                      child: Text(context.tr('Mark all read')),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.divider),
              Expanded(
                child: !ready
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          if (hasNew) ...[
                            const _Section('New'),
                            for (final chat in unreadChats)
                              _row(
                                context,
                                unread: true,
                                avatar: AppAvatar(
                                  name: chat.name,
                                  seed: chat.otherUserId.isEmpty
                                      ? chat.id
                                      : chat.otherUserId,
                                  photoUrl: chat.avatarUrl,
                                  size: 44,
                                  ink: chat.isGroup,
                                  badge: CountPill(chat.unreadCount),
                                  ringColor: c.highlightRow,
                                ),
                                actor: chat.name,
                                body:
                                    ' sent ${chat.unreadCount == 1 ? 'a message' : '${chat.unreadCount} messages'}',
                                detail: chat.lastMessage,
                                time: ago(chat.lastMessageTime, now),
                                onTap: () => _open(
                                  ChatScreen(
                                    chatId: chat.id,
                                    otherUserId: chat.otherUserId,
                                    otherUserName: chat.name,
                                    otherUserPhotoUrl: chat.avatarUrl,
                                  ),
                                ),
                              ),
                            for (final channel in unreadChannels)
                              _row(
                                context,
                                unread: true,
                                avatar: _hash(context, channel.name),
                                actor: '#${channel.name}',
                                body: ' has new messages',
                                detail: channel.lastMessageText ?? '',
                                time: channel.lastMessageTime == null
                                    ? ''
                                    : ago(channel.lastMessageTime!, now),
                                onTap: () =>
                                    _open(ChannelChatScreen(channel: channel)),
                              ),
                          ],
                          if (soon.isNotEmpty) ...[
                            const _Section('Coming up'),
                            for (final event in soon)
                              _row(
                                context,
                                unread: false,
                                avatar: AppAvatar(
                                  name: event.title,
                                  seed: event.id,
                                  size: 44,
                                  icon: LucideIcons.calendar,
                                ),
                                actor: event.title,
                                body:
                                    ' starts ${relativeStart(event.startTime, now)}',
                                detail: '${event.category} · ${event.platform}',
                                time: weekdayTime(event.startTime),
                                onTap: () =>
                                    _open(EventDetailScreen(event: event)),
                              ),
                          ],
                          Padding(
                            padding: const EdgeInsets.all(28),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.check,
                                    size: 16,
                                    color: c.successText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    hasNew
                                        ? 'That is everything new'
                                        : 'You are all caught up',
                                    style: AppType.body(
                                      13.5,
                                      weight: FontWeight.w600,
                                    ).copyWith(color: c.successText),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hash(BuildContext context, String name) {
    final tone = avatarTone(name);
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        '#',
        style: AppType.mono(
          18,
          height: 1,
          weight: FontWeight.w700,
        ).copyWith(color: tone.foreground),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required bool unread,
    required Widget avatar,
    required String actor,
    required String body,
    required String detail,
    required String time,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return Material(
      color: unread ? c.highlightRow : c.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: actor,
                        style: AppType.body(14.5, weight: FontWeight.w700),
                        children: [
                          TextSpan(text: body, style: AppType.body(14.5)),
                        ],
                      ),
                    ),
                    if (detail.isNotEmpty)
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(13).copyWith(color: c.textMuted),
                      ),
                    if (time.isNotEmpty)
                      Text(
                        time,
                        style: AppType.body(12).copyWith(color: c.textMuted),
                      ),
                  ],
                ),
              ),
              if (unread)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.circle,
                    size: 10,
                    color: c.primary,
                    semanticLabel: 'Unread',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String label;

  const _Section(this.label);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: SectionLabel(label),
  );
}
