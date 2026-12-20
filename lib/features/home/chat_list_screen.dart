import '../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/lists.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../chat/chat_screen.dart';
import '../chat/data/message_service.dart';
import '../chat/models/chat_model.dart';
import '../presence/presence.dart';
import '../search/data/user_search.dart';
import '../search/presentation/user_search_screen.dart';

enum ChatFilter { all, unread, groups }

/// The chats that pass the filter and the search text.
List<ChatPreview> filterChats(
  List<ChatPreview> chats,
  ChatFilter filter,
  String query,
) => [
  for (final chat in chats)
    if (switch (filter) {
          ChatFilter.all => true,
          ChatFilter.unread => chat.unreadCount > 0,
          ChatFilter.groups => chat.isGroup,
        } &&
        (query.trim().isEmpty ||
            matchesQuery(query, [chat.name, chat.username, chat.lastMessage])))
      chat,
];

/// Messages: search, filters, who is online and the conversations.
class ChatListScreen extends StatefulWidget {
  /// Set next to a chat pane: opens the chat there instead of a new screen.
  final ValueChanged<ChatPreview>? onOpen;
  final String? selectedChatId;

  const ChatListScreen({super.key, this.onOpen, this.selectedChatId});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _search = TextEditingController();
  final _chats = MessageService().getUserChatsStream();
  var _filter = ChatFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(ChatPreview chat) {
    if (widget.onOpen != null) return widget.onOpen!(chat);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: chat.id,
          otherUserId: chat.otherUserId,
          otherUserName: chat.name,
          otherUserPhotoUrl: chat.avatarUrl,
        ),
      ),
    );
  }

  void _newChat() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const UserSearchScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surface,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newChat,
        icon: const Icon(LucideIcons.messageCirclePlus),
        label: const Text('New chat'),
      ),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<ChatPreview>>(
          stream: _chats,
          builder: (context, snapshot) {
            final all = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context),
                _filters(all ?? const []),
                Expanded(child: _body(context, snapshot)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.tr('Messages'),
                    style: text.headlineLarge,
                  ),
                ),
              ),
              AppIconButton(
                icon: LucideIcons.userPlus,
                label: 'New group',
                onPressed: _newChat,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search chats…',
              prefixIcon: const Icon(LucideIcons.search, size: 20),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(LucideIcons.x, size: 18),
                    ),
              fillColor: context.colors.bubble,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
                borderSide: BorderSide.none,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(List<ChatPreview> all) {
    final unread = all.where((chat) => chat.unreadCount > 0).length;
    return SizedBox(
      height: AppSize.touch,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final (value, label) in [
            (ChatFilter.all, 'All'),
            (ChatFilter.unread, unread > 0 ? 'Unread · $unread' : 'Unread'),
            (ChatFilter.groups, 'Groups'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: AppChip(
                label: label,
                selected: _filter == value,
                onTap: () => setState(() => _filter = value),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AsyncSnapshot<List<ChatPreview>> snap) {
    if (snap.hasError) {
      return const EmptyState(
        icon: LucideIcons.circleAlert,
        message: 'Could not load your chats',
      );
    }
    final all = snap.data;
    if (all == null) return const Center(child: CircularProgressIndicator());

    final shown = filterChats(all, _filter, _search.text);
    if (shown.isEmpty) {
      return EmptyState(
        icon: LucideIcons.messageCircle,
        message: all.isEmpty
            ? 'No chats yet. Start a conversation.'
            : 'No chats found',
        action: all.isEmpty ? 'New chat' : null,
        onAction: _newChat,
      );
    }

    return ListView(
      // Room for the floating button.
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (_filter == ChatFilter.all && _search.text.isEmpty)
          _OnlineRow(chats: all, onOpen: _open),
        for (final chat in shown) _tile(chat),
      ],
    );
  }

  Widget _tile(ChatPreview chat) {
    final tile = ChatListTile(
      name: chat.name.isEmpty ? 'Unknown' : chat.name,
      seed: chat.otherUserId.isEmpty ? chat.id : chat.otherUserId,
      photoUrl: chat.avatarUrl,
      message: chat.lastMessage.isEmpty ? 'No messages yet' : chat.lastMessage,
      time: chat.formattedTime,
      unread: chat.unreadCount,
      group: chat.isGroup,
      selected: chat.id == widget.selectedChatId,
      onTap: () => _open(chat),
    );
    if (chat.isGroup) return tile;
    // The dot follows the person, not the chat document.
    return UserBuilder(
      userId: chat.otherUserId,
      builder: (context, data) => ChatListTile(
        name: tile.name,
        seed: tile.seed,
        photoUrl: tile.photoUrl,
        message: tile.message,
        time: tile.time,
        unread: tile.unread,
        selected: tile.selected,
        online: isOnline(data?['lastActiveAt'], DateTime.now()),
        onTap: tile.onTap,
      ),
    );
  }
}

/// Contacts who are online now, to start a conversation with one tap.
class _OnlineRow extends StatelessWidget {
  final List<ChatPreview> chats;
  final ValueChanged<ChatPreview> onOpen;

  const _OnlineRow({required this.chats, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    // A person per direct chat; the most recent twelve are looked at.
    final direct = [
      for (final chat in chats)
        if (!chat.isGroup && chat.otherUserId.isNotEmpty) chat,
    ].take(12).toList();
    if (direct.isEmpty) return const SizedBox.shrink();

    final profiles = [
      for (final chat in direct) UserCache.instance.watch(chat.otherUserId),
    ];
    final c = context.colors;
    return ListenableBuilder(
      listenable: Listenable.merge(profiles),
      builder: (context, _) {
        final now = DateTime.now();
        final online = [
          for (final (i, chat) in direct.indexed)
            if (isOnline(profiles[i].value?['lastActiveAt'], now)) chat,
        ];
        if (online.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.divider)),
          ),
          child: SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: online.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (context, i) {
                final chat = online[i];
                return Semantics(
                  button: true,
                  label: '${chat.name}, online',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onOpen(chat),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    child: SizedBox(
                      width: 56,
                      child: Column(
                        children: [
                          AppAvatar(
                            name: chat.name,
                            seed: chat.otherUserId,
                            photoUrl: chat.avatarUrl,
                            size: 52,
                            online: true,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            chat.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body(
                              12,
                            ).copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
