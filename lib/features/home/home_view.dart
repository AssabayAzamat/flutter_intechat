import '../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/events.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../ai_advisor/data/recommendation.dart';
import '../ai_advisor/presentation/advisor_card.dart';
import '../auth/models/user_model.dart';
import '../channels/models/channel_model.dart';
import '../conference/categories.dart';
import '../conference/models/conference_model.dart';

/// Everything the home screen shows. Null lists are still loading.
class HomeData {
  final String userId;
  final List<CommunityConference> live;
  final List<CommunityConference>? upcoming;
  final List<Channel>? channels;
  final bool Function(Channel) isUnread;
  final Recommendation suggestion;
  final List<UserModel> people;
  final bool hasNews;
  final bool eventsFailed;

  const HomeData({
    required this.userId,
    required this.suggestion,
    required this.isUnread,
    this.live = const [],
    this.upcoming,
    this.channels,
    this.people = const [],
    this.hasNews = false,
    this.eventsFailed = false,
  });
}

class HomeActions {
  final VoidCallback search;
  final VoidCallback notifications;
  final VoidCallback newChat;
  final VoidCallback hostEvent;
  final VoidCallback events;
  final VoidCallback schedule;
  final VoidCallback channels;
  final VoidCallback seePath;
  final VoidCallback? askAi;
  final void Function(Channel) openChannel;
  final void Function(CommunityConference) openEvent;
  final void Function(CommunityConference) join;
  final void Function(CommunityConference) toggleStar;
  final void Function(UserModel) message;

  const HomeActions({
    required this.search,
    required this.notifications,
    required this.newChat,
    required this.hostEvent,
    required this.events,
    required this.schedule,
    required this.channels,
    required this.seePath,
    required this.openChannel,
    required this.openEvent,
    required this.join,
    required this.toggleStar,
    required this.message,
    this.askAi,
  });
}

/// Home: a single column on phones and tablets; on desktop a feed with a
/// right panel.
class HomeView extends StatefulWidget {
  final HomeData data;
  final HomeActions actions;
  final bool desktop;

  /// The community feed card; absent where the feed is off.
  final Widget? feed;

  const HomeView({
    super.key,
    required this.data,
    required this.actions,
    required this.desktop,
    this.feed,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _channelsOnly = false;

  HomeData get data => widget.data;
  HomeActions get actions => widget.actions;

  @override
  Widget build(BuildContext context) =>
      widget.desktop ? _desktop(context) : _narrow(context);

  Widget _narrow(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Create',
        onPressed: () => _showCreate(context),
        child: const Icon(LucideIcons.plus),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: ListView(
                // Room for the floating button.
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: _spaced(
                  _channelsOnly
                      ? [_channelsCard(context, all: true)]
                      : [
                          ..._liveBanners(),
                          _advisor(),
                          _upcomingCard(context),
                          ?widget.feed,
                          _channelsCard(context),
                          if (data.people.isNotEmpty) _peopleCard(context),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _desktop(BuildContext context) {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: _spaced([
                    _topBar(context),
                    ..._liveBanners(),
                    _upcomingCard(context),
                    ?widget.feed,
                    _channelsCard(context, all: true),
                  ]),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 336,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 24, 24, 24),
              children: _spaced([
                _advisor(),
                if (data.people.isNotEmpty) _peopleCard(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _spaced(List<Widget> children) => [
    for (final child in children)
      Padding(padding: const EdgeInsets.only(bottom: 14), child: child),
  ];

  Widget _header(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              const AppAvatar(name: 'Inte Chat', ink: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'InteChat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge,
                    ),
                    Text(
                      'Developer community',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: LucideIcons.search,
                label: context.tr('Search'),
                onPressed: actions.search,
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: LucideIcons.bell,
                label: data.hasNews ? 'Notifications, new' : 'Notifications',
                dot: data.hasNews,
                onPressed: actions.notifications,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              AppChip(
                label: 'For you',
                selected: !_channelsOnly,
                onTap: () => setState(() => _channelsOnly = false),
              ),
              const SizedBox(width: 8),
              AppChip(
                label: context.tr('Channels'),
                selected: _channelsOnly,
                onTap: () => setState(() => _channelsOnly = true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
              side: BorderSide(color: c.border),
            ),
            child: InkWell(
              onTap: actions.search,
              borderRadius: BorderRadius.circular(AppRadius.button),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  height: 46,
                  child: Row(
                    children: [
                      Icon(LucideIcons.search, size: 19, color: c.textMuted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Search people, channels, events',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.body(14).copyWith(color: c.textMuted),
                        ),
                      ),
                      Text(
                        '⌘K',
                        style: AppType.mono(12).copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        AppIconButton(
          icon: LucideIcons.bell,
          label: data.hasNews ? 'Notifications, new' : 'Notifications',
          dot: data.hasNews,
          onPressed: actions.notifications,
        ),
        const SizedBox(width: 12),
        AppButton(
          label: 'New chat',
          icon: LucideIcons.plus,
          onPressed: actions.newChat,
        ),
      ],
    );
  }

  void _showCreate(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        Widget item(IconData icon, String label, VoidCallback action) =>
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.pop(sheet);
                action();
              },
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              item(
                LucideIcons.messageCirclePlus,
                'New chat or group',
                actions.newChat,
              ),
              item(LucideIcons.calendarPlus, 'Host event', actions.hostEvent),
              item(LucideIcons.hash, 'Browse channels', actions.channels),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _liveBanners() => [
    for (final event in data.live) _LiveEvent(event: event, actions: actions),
  ];

  Widget _advisor() => AdvisorCard(
    suggestion: data.suggestion,
    onSeePath: actions.seePath,
    onAskAi: actions.askAi,
  );

  Widget _title(
    BuildContext context,
    String title,
    String action,
    VoidCallback onAction,
  ) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      TextButton(onPressed: onAction, child: Text(action)),
    ],
  );

  Widget _loading() => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );

  Widget _upcomingCard(BuildContext context) {
    final events = data.upcoming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, 'Upcoming', 'Calendar', actions.schedule),
        if (data.eventsFailed)
          const AppCard(child: Text('Could not load events'))
        else if (events == null)
          _loading()
        else if (events.isEmpty)
          AppCard(
            child: EmptyState(
              icon: LucideIcons.calendar,
              message: 'No upcoming events yet',
              action: 'Host one',
              onAction: actions.hostEvent,
            ),
          )
        else
          for (final event in events.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: EventCard(
                title: event.title,
                category: event.category,
                categoryColor: categoryColor(event.category),
                platform: event.platform,
                startTime: event.startTime,
                meta:
                    '${DateFormat('EEE HH:mm').format(event.startTime)} · '
                    '${event.hostName} · '
                    '${event.interestedUserIds.length} going',
                starred: event.interestedUserIds.contains(data.userId),
                onTap: () => actions.openEvent(event),
                onStar: () => actions.toggleStar(event),
              ),
            ),
      ],
    );
  }

  Widget _channelsCard(BuildContext context, {bool all = false}) {
    final c = context.colors;
    final channels = data.channels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, 'Active channels', 'See all', actions.channels),
        if (channels == null)
          _loading()
        else if (channels.isEmpty)
          AppCard(
            child: EmptyState(
              icon: LucideIcons.hash,
              message: 'You have not joined a channel yet',
              action: 'Browse channels',
              onAction: actions.channels,
            ),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final channel in channels.take(all ? channels.length : 3))
                  ListTile(
                    onTap: () => actions.openChannel(channel),
                    leading: Text(
                      '#',
                      style: AppType.mono(18).copyWith(color: c.textFaint),
                    ),
                    title: Text(
                      channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.body(
                        15,
                        weight: data.isUnread(channel)
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      channel.lastMessageText ?? 'No messages yet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: data.isUnread(channel)
                        ? Icon(
                            Icons.circle,
                            size: 10,
                            color: c.primary,
                            semanticLabel: 'Unread',
                          )
                        : null,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _peopleCard(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('People to meet', style: text.titleMedium),
          const SizedBox(height: 6),
          for (final person in data.people)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  AppAvatar(
                    name: person.name,
                    seed: person.id,
                    photoUrl: person.photoUrl,
                    size: 40,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          person.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall,
                        ),
                        Text(
                          '@${person.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.mono(
                            12,
                          ).copyWith(color: context.colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  AppButton(
                    label: context.tr('Message'),
                    kind: AppButtonKind.soft,
                    onPressed: () => actions.message(person),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The live banner with the first people who said they are going.
class _LiveEvent extends StatelessWidget {
  final CommunityConference event;
  final HomeActions actions;

  const _LiveEvent({required this.event, required this.actions});

  @override
  Widget build(BuildContext context) {
    final going = event.interestedUserIds;
    final shown = going.take(3).toList();
    final profiles = [for (final id in shown) UserCache.instance.watch(id)];
    return ListenableBuilder(
      listenable: Listenable.merge(profiles),
      builder: (context, _) => LiveBanner(
        eyebrow: 'Event · ${event.category} · ${event.platform}',
        title: event.title,
        meta: 'Hosted by ${event.hostName} · ${going.length} going',
        people: [
          for (final (i, id) in shown.indexed)
            (
              name: profiles[i].value?['name'] as String? ?? '',
              seed: id,
              photoUrl: profiles[i].value?['photoUrl'] as String? ?? '',
            ),
        ],
        extra: going.length - shown.length,
        action: 'Join',
        onJoin: () => actions.join(event),
        onTap: () => actions.openEvent(event),
      ),
    );
  }
}
