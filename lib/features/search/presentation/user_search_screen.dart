import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/avatar.dart';
import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../auth/models/user_model.dart';
import '../../chat/chat_screen.dart';
import '../../chat/create_group_screen.dart';
import '../../chat/data/message_service.dart';
import '../data/user_search.dart';

/// What the footer button does for a number of selected people.
({String label, bool enabled}) selectionAction({
  required int selected,
  required bool addingToGroup,
}) {
  if (addingToGroup) {
    return (
      label: selected == 0
          ? 'Select people to add'
          : 'Add $selected ${selected == 1 ? 'member' : 'members'}',
      enabled: selected > 0,
    );
  }
  return switch (selected) {
    0 => (label: 'Select people', enabled: false),
    1 => (label: 'Open chat', enabled: true),
    _ => (label: 'Next: create group ($selected)', enabled: true),
  };
}

/// New chat: pick one person for a direct chat, or several for a group.
class UserSearchScreen extends StatefulWidget {
  /// Adding members to an existing group instead of starting a chat.
  final bool isSelectionMode;
  final List<String>? excludedUserIds;
  final Function(List<UserModel>)? onUsersSelected;

  const UserSearchScreen({
    super.key,
    this.isSelectionMode = false,
    this.excludedUserIds,
    this.onUsersSelected,
  });

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  final _search = TextEditingController();
  List<UserModel> _results = [];
  bool _searching = false;
  bool _searched = false;
  bool _opening = false;
  final Map<String, UserModel> _selected = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggle(UserModel user) {
    setState(() {
      if (_selected.remove(user.id) == null) _selected[user.id] = user;
    });
  }

  Future<void> _find(String query) async {
    if (query.trim().isEmpty) {
      return setState(() {
        _results = [];
        _searched = false;
      });
    }
    setState(() {
      _searching = true;
      _searched = true;
    });
    try {
      final me = FirebaseAuth.instance.currentUser?.uid;
      final excluded = widget.excludedUserIds ?? [];
      final found = (await searchUsers(
        query,
      )).where((u) => u.id != me && !excluded.contains(u.id)).toList();
      // A newer query may have started meanwhile.
      if (!mounted || query != _search.text) return;
      setState(() {
        _results = found;
        _searching = false;
      });
    } catch (e) {
      if (mounted) setState(() => _searching = false);
      _say('Search error: $e');
    }
  }

  Future<void> _openChat(UserModel user) async {
    setState(() => _opening = true);
    try {
      final chatId = await MessageService().getOrCreateChat(
        otherUserId: user.id,
        otherUserName: user.name,
        otherUserPhotoUrl: user.photoUrl,
        otherUsername: user.username,
      );
      if (!mounted) return;
      // Replaces this screen: back from the chat returns to the list.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chatId,
            otherUserId: user.id,
            otherUserName: user.name,
            otherUserPhotoUrl: user.photoUrl,
          ),
        ),
      );
    } catch (e) {
      _say('Error: $e');
      if (mounted) setState(() => _opening = false);
    }
  }

  void _next() {
    final people = _selected.values.toList();
    if (widget.isSelectionMode) {
      widget.onUsersSelected?.call(people);
      Navigator.pop(context);
    } else if (people.length == 1) {
      _openChat(people.single);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreateGroupScreen(selectedUsers: {..._selected}),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final action = selectionAction(
      selected: _selected.length,
      addingToGroup: widget.isSelectionMode,
    );

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.x),
        ),
        title: Text(
          widget.isSelectionMode ? 'Add people' : 'New chat',
          style: text.titleLarge,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: TextField(
              controller: _search,
              autofocus: true,
              onChanged: _find,
              decoration: InputDecoration(
                hintText: 'Search by name or username',
                prefixIcon: const Icon(LucideIcons.search, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          _search.clear();
                          _find('');
                        },
                      ),
              ),
            ),
          ),
          if (_selected.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final user in _selected.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(user.name),
                        avatar: AppAvatar(
                          name: user.name,
                          seed: user.id,
                          photoUrl: user.photoUrl,
                          size: 24,
                        ),
                        deleteButtonTooltipMessage: 'Remove ${user.name}',
                        onDeleted: () => _toggle(user),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(child: _list(context)),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.divider)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.isSelectionMode)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Pick one person for a direct chat, or 2+ for a group',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ),
                  AppButton(
                    label: action.label,
                    expand: true,
                    loading: _opening,
                    onPressed: action.enabled ? _next : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    final c = context.colors;
    if (_searching) return const Center(child: CircularProgressIndicator());
    if (!_searched) {
      return const EmptyState(
        icon: LucideIcons.users,
        message: 'Search for people by name or @username',
      );
    }
    if (_results.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.searchX,
        message: 'No users found. Try a different name.',
      );
    }
    return ListView(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: SectionLabel('Results'),
        ),
        for (final user in _results)
          CheckboxListTile(
            value: _selected.containsKey(user.id),
            onChanged: (_) => _toggle(user),
            controlAffinity: ListTileControlAffinity.trailing,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            secondary: AppAvatar(
              name: user.name,
              seed: user.id,
              photoUrl: user.photoUrl,
              size: 44,
            ),
            title: Text(
              user.name,
              style: AppType.body(15, weight: FontWeight.w600),
            ),
            subtitle: Text(
              '@${user.username}',
              style: AppType.mono(12.5).copyWith(color: c.textMuted),
            ),
          ),
      ],
    );
  }
}
