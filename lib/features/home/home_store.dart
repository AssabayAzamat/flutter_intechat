import 'dart:async';

import 'package:flutter/foundation.dart';

import '../channels/data/channel_service.dart';
import '../channels/models/channel_model.dart';
import '../chat/data/message_service.dart';
import '../chat/models/chat_model.dart';
import '../conference/data/conference_service.dart';
import '../conference/models/conference_model.dart';

/// Latest values of what the shell and the home screen show, listened to once.
/// Widgets come and go with the layout; the data stays.
class HomeStore extends ChangeNotifier {
  HomeStore(this.userId) {
    final channelService = ChannelService();
    _listen(ConferenceService().getConferences(), (v) => events = v);
    _listen(channelService.getUserChannels(userId), (v) => channels = v);
    _listen(channelService.readTimes(userId), (v) => _reads = v);
    _listen(MessageService().getUserChatsStream(), (v) => chats = v);
  }

  final String userId;
  final _subscriptions = <StreamSubscription<Object?>>[];

  List<CommunityConference>? events;
  List<Channel>? channels;
  List<ChatPreview>? chats;
  Map<String, DateTime> _reads = {};
  Object? eventsError;

  void _listen<T>(Stream<T> stream, void Function(T) store) {
    _subscriptions.add(
      stream.listen(
        (value) {
          store(value);
          notifyListeners();
        },
        onError: (Object e) {
          debugPrint('Home data: $e');
          if (T == List<CommunityConference>) eventsError = e;
          notifyListeners();
        },
      ),
    );
  }

  /// Joined channels, the most recently written first.
  List<Channel> get recentChannels {
    final none = DateTime.fromMillisecondsSinceEpoch(0);
    return [...?channels]..sort(
      (a, b) =>
          (b.lastMessageTime ?? none).compareTo(a.lastMessageTime ?? none),
    );
  }

  bool isUnread(Channel channel) =>
      channel.hasUnread(userId, _reads[channel.id]);

  int get unreadChats => (chats ?? [])
      .where((chat) => !chat.isMuted)
      .fold(0, (total, chat) => total + chat.unreadCount);

  bool get hasNews => unreadChats > 0 || (channels ?? []).any(isUnread);

  List<CommunityConference> get live => [...?events?.where((e) => e.isLive)];

  List<CommunityConference> get upcoming => [
    ...?events?.where((e) => e.isUpcoming),
  ];

  /// Categories of every event the user marked.
  List<String> get markedCategories => [
    for (final event in events ?? <CommunityConference>[])
      if (event.interestedUserIds.contains(userId)) event.category,
  ];

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
