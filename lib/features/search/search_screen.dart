import 'dart:async';

import 'package:flutter/material.dart';

import '../auth/models/user_model.dart';
import '../channels/data/channel_service.dart';
import '../channels/models/channel_model.dart';
import '../channels/presentation/channel_chat_screen.dart';
import '../chat/user_profile_screen.dart';
import '../conference/data/conference_service.dart';
import '../conference/models/conference_model.dart';
import '../conference/presentation/widgets/conference_card.dart';
import 'user_search.dart';

/// One search box over people, channels and events.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _channels = ChannelService().getAllChannels().first;
  final _events = ConferenceService().getConferences().first;
  Timer? _debounce;
  String _query = '';
  List<UserModel> _people = [];
  List<Channel> _foundChannels = [];
  List<CommunityConference> _foundEvents = [];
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
    super.dispose();
  }

  void _onChanged(String value) {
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
      final people = await searchUsers(query);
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

  Widget _header(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _results() {
    if (_query.isEmpty) {
      return const Center(child: Text('Search people, channels and events'));
    }
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!));
    if (_people.isEmpty && _foundChannels.isEmpty && _foundEvents.isEmpty) {
      return const Center(child: Text('Nothing found'));
    }
    return ListView(
      children: [
        if (_people.isNotEmpty) _header('People'),
        for (final user in _people)
          ListTile(
            leading: CircleAvatar(
              backgroundImage: user.photoUrl.isEmpty
                  ? null
                  : NetworkImage(user.photoUrl),
              child: user.photoUrl.isEmpty
                  ? Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase())
                  : null,
            ),
            title: Text(user.name),
            subtitle: Text('@${user.username}'),
            onTap: () => _open(UserProfileScreen(userId: user.id)),
          ),
        if (_foundChannels.isNotEmpty) _header('Channels'),
        for (final channel in _foundChannels)
          ListTile(
            leading: Text(
              channel.iconEmoji,
              style: const TextStyle(fontSize: 28),
            ),
            title: Text(channel.displayName),
            subtitle: Text(channel.description),
            onTap: () => _open(ChannelChatScreen(channel: channel)),
          ),
        if (_foundEvents.isNotEmpty) _header('Events'),
        for (final event in _foundEvents)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConferenceCard(conference: event),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'Search',
            border: InputBorder.none,
            filled: false,
          ),
        ),
      ),
      body: _results(),
    );
  }
}
