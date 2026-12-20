import '../calls/incoming_call_listener.dart';
import '../../core/feature_flags.dart';
import '../feed/feed_screen.dart';
import '../feed/feed_widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/app_shell.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/tokens.dart';
import '../../core/users/user_cache.dart';
import '../ai_advisor/data/ai_service.dart';
import '../ai_advisor/data/recommendation.dart';
import '../ai_advisor/presentation/ai_chat_screen.dart';
import '../auth/models/user_model.dart';
import '../channels/models/channel_model.dart';
import '../channels/presentation/channel_chat_screen.dart';
import '../channels/presentation/channel_discovery_screen.dart';
import '../chat/chat_screen.dart';
import '../chat/data/message_service.dart';
import '../chat/models/chat_model.dart';
import '../conference/data/conference_service.dart';
import '../conference/models/conference_model.dart';
import '../conference/presentation/conference_list_screen.dart';
import '../conference/presentation/create_conference_screen.dart';
import '../conference/presentation/event_detail_screen.dart';
import '../events/my_schedule_screen.dart';
import '../notifications/notifications_screen.dart';
import '../presence/presence.dart';
import '../search/data/user_search.dart';
import '../search/presentation/search_screen.dart';
import '../search/presentation/user_search_screen.dart';
import '../settings/presentation/settings_screen.dart';
import 'chat_list_screen.dart';
import 'desktop_sidebar.dart';
import 'home_store.dart';
import 'home_view.dart';

/// The signed-in shell: five destinations in an adaptive layout.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _userId = FirebaseAuth.instance.currentUser!.uid;
  late final _store = HomeStore(_userId);
  var _current = AppDestination.home;

  /// The channel shown next to the sidebar on a wide screen.
  Channel? _channel;

  /// The chat shown next to the chat list from tablet width.
  ChatPreview? _chat;
  bool _askAi = false;
  List<UserModel> _people = [];

  @override
  void initState() {
    super.initState();
    AiService.isConfigured().then((value) {
      if (mounted) setState(() => _askAi = value);
    });
    suggestedPeople(_userId).then((people) {
      if (mounted) setState(() => _people = people);
    }, onError: (Object e) => debugPrint('People to meet: $e'));
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _select(AppDestination destination) {
    setState(() {
      _current = destination;
      _channel = null;
    });
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _join(CommunityConference event) async {
    final link = Uri.tryParse(event.meetingLink);
    if (link == null || event.meetingLink.isEmpty) {
      return _say('No meeting link available');
    }
    try {
      if (!await launchUrl(link, mode: LaunchMode.externalApplication)) {
        _say('Could not open the meeting link');
      }
    } catch (e) {
      _say('Could not open the meeting link: $e');
    }
  }

  Future<void> _toggleStar(CommunityConference event) async {
    try {
      await ConferenceService().toggleInterest(event.id);
    } catch (e) {
      _say('Could not update your schedule: $e');
    }
  }

  Future<void> _message(UserModel user) async {
    try {
      final chatId = await MessageService().getOrCreateChat(
        otherUserId: user.id,
        otherUserName: user.name,
        otherUserPhotoUrl: user.photoUrl,
        otherUsername: user.username,
      );
      if (!mounted) return;
      _open(
        ChatScreen(
          chatId: chatId,
          otherUserId: user.id,
          otherUserName: user.name,
          otherUserPhotoUrl: user.photoUrl,
        ),
      );
    } catch (e) {
      _say('Could not open the chat: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return IncomingCallListener(
      child: PresenceTracker(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                _open(const SearchScreen()),
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                _open(const SearchScreen()),
          },
          child: Focus(
            autofocus: true,
            child: UserBuilder(
              userId: _userId,
              builder: (context, profile) => ListenableBuilder(
                listenable: _store,
                builder: (context, _) => _shell(context, (
                  id: _userId,
                  name: profile?['name'] as String? ?? '',
                  photoUrl: profile?['photoUrl'] as String? ?? '',
                )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shell(BuildContext context, ShellUser user) {
    final desktop =
        ShellLayout.of(MediaQuery.sizeOf(context).width) == ShellLayout.desktop;
    final channel = desktop ? _channel : null;

    return AppShell(
      current: _current,
      onSelect: _select,
      user: user,
      unreadChats: _store.unreadChats,
      sidebar: DesktopSidebar(
        current: _current,
        openChannelId: channel?.id,
        onSelect: _select,
        channels: _store.recentChannels,
        isUnread: _store.isUnread,
        onChannel: (value) => setState(() => _channel = value),
        unreadChats: _store.unreadChats,
        liveEvents: _store.live.length,
        user: user,
        onAdvisor: _askAi ? () => _open(const AiChatScreen()) : null,
      ),
      body: channel != null
          ? ChannelChatScreen(key: ValueKey(channel.id), channel: channel)
          : IndexedStack(
              index: _current.index,
              children: [
                HomeView(
                  desktop: desktop,
                  data: _data(),
                  actions: _actions(desktop),
                  feed: kEnableFeed
                      ? FeedCard(
                          onSeeAll: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FeedScreen(),
                            ),
                          ),
                        )
                      : null,
                ),
                _chats(context),
                const ConferenceListScreen(),
                ChannelDiscoveryScreen(
                  onOpen: desktop
                      ? (value) => setState(() => _channel = value)
                      : null,
                ),
                const SettingsScreen(),
              ],
            ),
    );
  }

  /// Phones: the list. Wider: the list and the open chat side by side.
  Widget _chats(BuildContext context) {
    final wide =
        ShellLayout.of(MediaQuery.sizeOf(context).width) != ShellLayout.phone;
    if (!wide) return const ChatListScreen();
    final chat = _chat;
    return Row(
      children: [
        SizedBox(
          width: 360,
          child: ChatListScreen(
            selectedChatId: chat?.id,
            onOpen: (value) => setState(() => _chat = value),
          ),
        ),
        VerticalDivider(width: 1, color: context.colors.divider),
        Expanded(
          child: chat == null
              ? const EmptyState(
                  icon: LucideIcons.messageCircle,
                  message: 'Select a chat to start messaging',
                )
              : ChatScreen(
                  key: ValueKey(chat.id),
                  embedded: true,
                  chatId: chat.id,
                  otherUserId: chat.otherUserId,
                  otherUserName: chat.name,
                  otherUserPhotoUrl: chat.avatarUrl,
                ),
        ),
      ],
    );
  }

  HomeData _data() => HomeData(
    userId: _userId,
    live: _store.live,
    upcoming: _store.events == null ? null : _store.upcoming,
    eventsFailed: _store.eventsError != null,
    channels: _store.channels == null ? null : _store.recentChannels,
    isUnread: _store.isUnread,
    suggestion: recommend(_store.markedCategories),
    people: _people,
    hasNews: _store.hasNews,
  );

  HomeActions _actions(bool desktop) => HomeActions(
    search: () => _open(const SearchScreen()),
    notifications: () => _open(const NotificationsScreen()),
    newChat: () => _open(const UserSearchScreen()),
    hostEvent: () => _open(const CreateConferenceScreen()),
    events: () => _select(AppDestination.events),
    schedule: () => _open(const MyScheduleScreen()),
    channels: () => _select(AppDestination.channels),
    seePath: () => _open(
      ConferenceListScreen(
        initialCategory: recommend(_store.markedCategories).category,
      ),
    ),
    askAi: _askAi ? () => _open(const AiChatScreen()) : null,
    openChannel: (channel) => desktop
        ? setState(() => _channel = channel)
        : _open(ChannelChatScreen(channel: channel)),
    openEvent: (event) => _open(EventDetailScreen(event: event)),
    join: _join,
    toggleStar: _toggleStar,
    message: _message,
  );
}
