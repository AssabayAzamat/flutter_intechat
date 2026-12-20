import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/app_shell.dart';
import '../../core/ui/avatar.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../channels/models/channel_model.dart';

/// Navigation and joined channels, next to the content on wide screens.
class DesktopSidebar extends StatelessWidget {
  final AppDestination current;
  final String? openChannelId;
  final ValueChanged<AppDestination> onSelect;
  final List<Channel> channels;
  final bool Function(Channel) isUnread;
  final ValueChanged<Channel> onChannel;
  final int unreadChats;
  final int liveEvents;
  final ShellUser user;

  /// Null when the advisor is not configured.
  final VoidCallback? onAdvisor;

  const DesktopSidebar({
    super.key,
    required this.current,
    required this.onSelect,
    required this.channels,
    required this.isUnread,
    required this.onChannel,
    required this.user,
    this.openChannelId,
    this.unreadChats = 0,
    this.liveEvents = 0,
    this.onAdvisor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    Widget item(
      String label,
      Widget leading,
      VoidCallback onTap, {
      bool selected = false,
      bool bold = false,
      Widget? trailing,
    }) {
      final color = selected ? c.onPrimarySoft : c.textSecondary;
      return Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.small + 2),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.small + 2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    IconTheme.merge(
                      data: IconThemeData(color: color, size: 19),
                      child: leading,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(
                          14,
                          weight: selected || bold
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ).copyWith(color: bold ? c.text : color),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget destination(
      AppDestination value,
      String label, {
      Widget? trailing,
    }) => item(
      label,
      Icon(value.icon),
      () => onSelect(value),
      selected: current == value && openChannelId == null,
      trailing: trailing,
    );

    return Material(
      color: c.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('InteChat', style: text.titleLarge),
                Text('Developer community', style: text.bodySmall),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                destination(AppDestination.home, 'Home feed'),
                destination(
                  AppDestination.chats,
                  'Messages',
                  trailing: unreadChats > 0 ? CountPill(unreadChats) : null,
                ),
                destination(
                  AppDestination.events,
                  'Events',
                  trailing: liveEvents > 0 ? _livePill(c) : null,
                ),
                destination(AppDestination.channels, 'Channels'),
                if (onAdvisor != null)
                  item(
                    'AI advisor',
                    const Icon(LucideIcons.sparkles),
                    onAdvisor!,
                  ),
                if (channels.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 18, 12, 6),
                    child: SectionLabel('Your channels'),
                  ),
                  for (final channel in channels)
                    item(
                      channel.name,
                      Text(
                        '#',
                        style: AppType.mono(15).copyWith(color: c.textFaint),
                      ),
                      () => onChannel(channel),
                      selected: openChannelId == channel.id,
                      bold: isUnread(channel),
                      trailing: isUnread(channel)
                          ? Icon(
                              Icons.circle,
                              size: 9,
                              color: c.primary,
                              semanticLabel: 'Unread',
                            )
                          : null,
                    ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Material(
              color: c.bubble,
              borderRadius: BorderRadius.circular(AppRadius.button),
              child: InkWell(
                onTap: () => onSelect(AppDestination.me),
                borderRadius: BorderRadius.circular(AppRadius.button),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      AppAvatar(
                        name: user.name,
                        seed: user.id,
                        photoUrl: user.photoUrl,
                        size: 36,
                        online: true,
                        ringColor: c.bubble,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _livePill(AppColors c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: c.liveSoft,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Text(
      '$liveEvents LIVE',
      style: AppType.body(
        11,
        weight: FontWeight.w700,
      ).copyWith(color: c.liveText),
    ),
  );
}
