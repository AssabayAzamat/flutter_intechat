import '../../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/fields.dart';
import '../../../core/ui/lists.dart';
import '../../../core/ui/tokens.dart';
import '../../search/data/user_search.dart';
import '../data/channel_service.dart';
import '../models/channel_model.dart';
import 'channel_chat_screen.dart';

const channelCategories = [
  'Development',
  'Infrastructure',
  'Community',
  'General',
];

enum ChannelView { all, joined }

/// Channels shown for a tab, a category and a search text.
List<Channel> channelsFor(
  List<Channel> all, {
  required String userId,
  required ChannelView view,
  required String? category,
  required String query,
}) {
  final shown = [
    for (final channel in all)
      if ((view == ChannelView.all || channel.isMember(userId)) &&
          (category == null || channel.category == category) &&
          (query.trim().isEmpty ||
              matchesQuery(query, [channel.name, channel.description])))
        channel,
  ]..sort((a, b) => a.name.compareTo(b.name));
  return shown;
}

/// Browse, join and create channels.
class ChannelDiscoveryScreen extends StatefulWidget {
  /// Set on a wide screen to open a channel next to the sidebar.
  final ValueChanged<Channel>? onOpen;

  const ChannelDiscoveryScreen({super.key, this.onOpen});

  @override
  State<ChannelDiscoveryScreen> createState() => _ChannelDiscoveryScreenState();
}

class _ChannelDiscoveryScreenState extends State<ChannelDiscoveryScreen> {
  final _service = ChannelService();
  late final _channels = _service.getAllChannels();
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  final _search = TextEditingController();
  final _busy = <String>{};
  var _view = ChannelView.all;
  String? _category;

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

  Future<void> _toggle(Channel channel) async {
    if (_me.isEmpty) return;
    setState(() => _busy.add(channel.id));
    try {
      if (channel.isMember(_me)) {
        await _service.leaveChannel(channel.id, _me);
      } else {
        await _service.joinChannel(channel.id, _me);
      }
    } catch (e) {
      _say('Error: $e');
    } finally {
      if (mounted) setState(() => _busy.remove(channel.id));
    }
  }

  void _open(Channel channel) {
    if (!channel.isMember(_me)) {
      return _say('Join the channel first to access it');
    }
    if (widget.onOpen != null) return widget.onOpen!(channel);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChannelChatScreen(channel: channel)),
    );
  }

  Future<void> _seed() async {
    try {
      await _service.seedDefaultChannels();
    } catch (e) {
      _say('Error: $e');
    }
  }

  void _create() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _CreateChannelSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<List<Channel>>(
              stream: _channels,
              builder: (context, snapshot) {
                final all = snapshot.data;
                final joined = all?.where((ch) => ch.isMember(_me)).length ?? 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(context, all ?? const [], joined),
                    Expanded(child: _body(context, snapshot)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, List<Channel> all, int joined) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    // Only categories that have channels.
    final categories = [
      for (final category in channelCategories)
        if (all.any((ch) => ch.category == category)) category,
    ];

    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.tr('Channels'),
                    style: text.headlineLarge,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                icon: const Icon(LucideIcons.ellipsis),
                onSelected: (_) => _seed(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'seed',
                    child: Text('Add the default channels'),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              AppButton(
                label: context.tr('Create'),
                kind: AppButtonKind.ink,
                icon: LucideIcons.plus,
                onPressed: _create,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Find a channel',
              prefixIcon: const Icon(LucideIcons.search, size: 20),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(LucideIcons.x, size: 18),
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
          SizedBox(
            height: AppSize.touch + 12,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                _chip(
                  'All',
                  _view == ChannelView.all && _category == null,
                  () => setState(() {
                    _view = ChannelView.all;
                    _category = null;
                  }),
                ),
                _chip(
                  'Joined · $joined',
                  _view == ChannelView.joined,
                  () => setState(() {
                    _view = ChannelView.joined;
                    _category = null;
                  }),
                ),
                for (final category in categories)
                  _chip(
                    category,
                    _category == category,
                    () => setState(() {
                      _view = ChannelView.all;
                      _category = category;
                    }),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: AppChip(label: label, selected: selected, onTap: onTap),
  );

  Widget _body(BuildContext context, AsyncSnapshot<List<Channel>> snapshot) {
    if (snapshot.hasError) {
      return const EmptyState(
        icon: LucideIcons.circleAlert,
        message: 'Could not load channels',
      );
    }
    final all = snapshot.data;
    if (all == null) return const Center(child: CircularProgressIndicator());
    if (all.isEmpty) {
      return EmptyState(
        icon: LucideIcons.hash,
        message: 'No channels yet. Create the first one.',
        action: 'Create a channel',
        onAction: _create,
      );
    }

    final shown = channelsFor(
      all,
      userId: _me,
      view: _view,
      category: _category,
      query: _search.text,
    );
    if (shown.isEmpty) {
      return EmptyState(
        icon: LucideIcons.searchX,
        message: _view == ChannelView.joined && _search.text.isEmpty
            ? 'You have not joined a channel yet'
            : 'No channels found',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: shown.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final channel = shown[i];
        return ChannelTile(
          name: channel.name,
          description: channel.description,
          members: channel.memberCount,
          joined: channel.isMember(_me),
          busy: _busy.contains(channel.id),
          onTap: () => _open(channel),
          onToggle: () => _toggle(channel),
        );
      },
    );
  }
}

class _CreateChannelSheet extends StatefulWidget {
  const _CreateChannelSheet();

  @override
  State<_CreateChannelSheet> createState() => _CreateChannelSheetState();
}

class _CreateChannelSheetState extends State<_CreateChannelSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  var _category = channelCategories.first;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ChannelService().createChannel(
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category,
      );
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      // Above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('New channel', style: text.titleLarge),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Channel name',
                  hint: 'e.g. flutter-dev',
                  controller: _name,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Description',
                  controller: _description,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                Text('Category', style: text.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final category in channelCategories)
                      AppChip(
                        label: category,
                        selected: _category == category,
                        onTap: () => setState(() => _category = category),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Create channel',
                  expand: true,
                  loading: _busy,
                  onPressed: _create,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
