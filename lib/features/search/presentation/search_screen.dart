import '../../../core/l10n.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/avatar.dart';
import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/highlight.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../auth/models/user_model.dart';
import '../../channels/data/channel_service.dart';
import '../../channels/models/channel_model.dart';
import '../../channels/presentation/channel_chat_screen.dart';
import '../../chat/chat_screen.dart';
import '../../chat/data/message_service.dart';
import '../../conference/data/conference_service.dart';
import '../../conference/models/conference_model.dart';
import '../../conference/presentation/widgets/conference_tile.dart';
import '../../profile/user_profile_screen.dart';
import '../data/user_search.dart';

enum SearchTab { all, people, channels, events }

/// One search box over people, channels and events.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // Channels and events are searched on the device, in what is loaded once.
  final _channels = ChannelService().getAllChannels().first;
  final _events = ConferenceService().getConferences().first;
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  var _tab = SearchTab.all;
  List<UserModel> _people = [];
  List<Channel> _foundChannels = [];
  List<CommunityConference> _foundEvents = [];
  final _joined = <String>{};
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Awaited on the first search; a failure is reported there.
    _channels.ignore();
    _events.ignore();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _search(value.trim()),
    );
  }

  Future<void> _search(String query) async {
    setState(() {
      _query = query;
      _loading = query.isNotEmpty;
      _error = null;
    });
    if (query.isEmpty) return;
    try {
      final people = (await searchUsers(
        query,
      )).where((user) => user.id != _me).toList();
      final channels = (await _channels)
          .where((c) => matchesQuery(query, [c.name, c.description]))
          .toList();
      final events = (await _events)
          .where(
            (e) => matchesQuery(query, [e.title, e.description, e.category]),
          )
          .toList();
      // A newer query may have started meanwhile.
      if (!mounted || query != _query) return;
      setState(() {
        _people = people;
        _foundChannels = channels;
        _foundEvents = events;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || query != _query) return;
      setState(() {
        _error = 'Search failed: $e';
        _loading = false;
      });
    }
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _join(Channel channel) async {
    try {
      await ChannelService().joinChannel(channel.id, _me);
      if (mounted) setState(() => _joined.add(channel.id));
    } catch (e) {
      _say('Error: $e');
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
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search people, channels, events',
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () {
                            _controller.clear();
                            _onChanged('');
                          },
                        ),
                  fillColor: c.bubble,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Cancel')),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              if (_query.isNotEmpty && !_loading && _error == null) _tabs(),
              Expanded(child: _results(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    String label(String name, int count) => '$name · $count';
    final total = _people.length + _foundChannels.length + _foundEvents.length;
    return SizedBox(
      height: AppSize.touch + 8,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        children: [
          for (final (tab, text) in [
            (SearchTab.all, label('All', total)),
            (SearchTab.people, label('People', _people.length)),
            (SearchTab.channels, label('Channels', _foundChannels.length)),
            (SearchTab.events, label('Events', _foundEvents.length)),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: AppChip(
                label: text,
                selected: _tab == tab,
                onTap: () => setState(() => _tab = tab),
              ),
            ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    if (_query.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.search,
        message: 'Search people, channels and events',
      );
    }
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyState(icon: LucideIcons.circleAlert, message: _error!);
    }
    if (_people.isEmpty && _foundChannels.isEmpty && _foundEvents.isEmpty) {
      return EmptyState(
        icon: LucideIcons.searchX,
        message: 'Nothing found for "$_query"',
      );
    }

    final all = _tab == SearchTab.all;
    // On "All" each group shows a few results and a link to its tab.
    List<T> few<T>(List<T> items, SearchTab own) =>
        all ? items.take(3).toList() : items;
    Widget group(String title, int count, SearchTab own, List<Widget> rows) {
      if (rows.isEmpty || !(all || _tab == own)) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
            child: Row(
              children: [
                Expanded(child: SectionLabel('$title · $count')),
                if (all && count > rows.length)
                  TextButton(
                    onPressed: () => setState(() => _tab = own),
                    child: const Text('See all'),
                  ),
              ],
            ),
          ),
          ...rows,
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        group('People', _people.length, SearchTab.people, [
          for (final user in few(_people, SearchTab.people)) _person(user),
        ]),
        group('Channels', _foundChannels.length, SearchTab.channels, [
          for (final channel in few(_foundChannels, SearchTab.channels))
            _channel(channel),
        ]),
        group('Events', _foundEvents.length, SearchTab.events, [
          for (final event in few(_foundEvents, SearchTab.events))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: ConferenceTile(event: event),
            ),
        ]),
      ],
    );
  }

  Widget _person(UserModel user) {
    final c = context.colors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      onTap: () => _open(UserProfileScreen(userId: user.id)),
      leading: AppAvatar(
        name: user.name,
        seed: user.id,
        photoUrl: user.photoUrl,
        size: 44,
      ),
      title: HighlightedText(
        user.name,
        query: _query,
        style: AppType.body(15, weight: FontWeight.w600),
      ),
      subtitle: HighlightedText(
        '@${user.username}',
        query: _query,
        style: AppType.mono(12.5).copyWith(color: c.textMuted),
      ),
      trailing: AppButton(
        label: context.tr('Message'),
        kind: AppButtonKind.soft,
        onPressed: () => _message(user),
      ),
    );
  }

  Widget _channel(Channel channel) {
    final c = context.colors;
    final tone = avatarTone(channel.name);
    final member = channel.isMember(_me) || _joined.contains(channel.id);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      onTap: member
          ? () => _open(ChannelChatScreen(channel: channel))
          : () => _say('Join the channel first to access it'),
      leading: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        child: Text(
          '#',
          style: AppType.mono(
            18,
            height: 1,
            weight: FontWeight.w700,
          ).copyWith(color: tone.foreground),
        ),
      ),
      title: HighlightedText(
        channel.name,
        query: _query,
        style: AppType.body(15, weight: FontWeight.w600),
      ),
      subtitle: HighlightedText(
        channel.description,
        query: _query,
        maxLines: 1,
        style: AppType.body(13).copyWith(color: c.textMuted),
      ),
      trailing: AppButton(
        label: member ? 'Joined' : 'Join',
        kind: member ? AppButtonKind.soft : AppButtonKind.primary,
        onPressed: member ? null : () => _join(channel),
      ),
    );
  }
}
