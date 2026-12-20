import '../l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'avatar.dart';
import 'tokens.dart';
import 'type.dart';

enum AppDestination {
  home('Home', LucideIcons.house),
  chats('Chats', LucideIcons.messageCircle),
  events('Events', LucideIcons.calendar),
  channels('Channels', LucideIcons.hash),
  me('Me', LucideIcons.user);

  const AppDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum ShellLayout {
  phone,
  tablet,
  desktop;

  static ShellLayout of(double width) => width < 768
      ? phone
      : width < 1200
      ? tablet
      : desktop;
}

typedef ShellUser = ({String id, String name, String photoUrl});

/// Adaptive navigation: a bottom bar on phones, a rail on tablets, and a dark
/// rail with a sidebar on desktop. It only presents; the caller holds state.
class AppShell extends StatelessWidget {
  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;
  final Widget body;
  final int unreadChats;
  final ShellUser user;

  /// Desktop only, between the rail and the content.
  final Widget sidebar;

  const AppShell({
    super.key,
    required this.current,
    required this.onSelect,
    required this.body,
    required this.sidebar,
    required this.user,
    this.unreadChats = 0,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) => switch (ShellLayout.of(box.maxWidth)) {
        ShellLayout.phone => Scaffold(
          body: body,
          bottomNavigationBar: _bar(context, c),
        ),
        ShellLayout.tablet => Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                _rail(context),
                VerticalDivider(width: 1, color: c.divider),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ShellLayout.desktop => Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                const _SpaceRail(),
                SizedBox(width: 260, child: sidebar),
                VerticalDivider(width: 1, color: c.border),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      },
    );
  }

  Widget _icon(BuildContext context, AppDestination destination) {
    if (destination == AppDestination.me) {
      return AppAvatar(
        name: user.name,
        seed: user.id,
        photoUrl: user.photoUrl,
        size: 24,
      );
    }
    final icon = Icon(destination.icon);
    if (destination != AppDestination.chats || unreadChats == 0) return icon;
    return Badge.count(
      count: unreadChats,
      backgroundColor: context.colors.primary,
      textColor: AppColors.onFill,
      child: icon,
    );
  }

  Widget _bar(BuildContext context, AppColors c) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: c.border)),
    ),
    child: NavigationBar(
      selectedIndex: current.index,
      onDestinationSelected: (index) => onSelect(AppDestination.values[index]),
      destinations: [
        for (final destination in AppDestination.values)
          NavigationDestination(
            icon: _icon(context, destination),
            label: context.tr(destination.label),
          ),
      ],
    ),
  );

  Widget _rail(BuildContext context) {
    final c = context.colors;
    // Scrolls when a landscape tablet is too short for five items.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              backgroundColor: c.surface,
              indicatorColor: c.primarySoft,
              labelType: NavigationRailLabelType.all,
              selectedIndex: current.index,
              onDestinationSelected: (index) =>
                  onSelect(AppDestination.values[index]),
              selectedIconTheme: IconThemeData(color: c.link, size: 22),
              unselectedIconTheme: IconThemeData(color: c.textMuted, size: 22),
              selectedLabelTextStyle: AppType.body(
                11.5,
                weight: FontWeight.w600,
              ).copyWith(color: c.link),
              unselectedLabelTextStyle: AppType.body(
                11.5,
                weight: FontWeight.w600,
              ).copyWith(color: c.textMuted),
              destinations: [
                for (final destination in AppDestination.values)
                  NavigationRailDestination(
                    icon: _icon(context, destination),
                    label: Text(context.tr(destination.label)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark 72px rail. The app has one community, so it holds one item.
class _SpaceRail extends StatelessWidget {
  const _SpaceRail();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget square(String text, Color fill, Color color) => Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: AppType.heading(17).copyWith(color: color),
      ),
    );

    return Container(
      width: 72,
      color: c.ink,
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          square('ic', c.primary, AppColors.onFill),
          Container(
            width: 28,
            height: 2,
            margin: const EdgeInsets.symmetric(vertical: 14),
            color: c.ink2,
          ),
          Semantics(
            label: 'InteChat community, selected',
            excludeSemantics: true,
            child: square('IC', AppColors.onFill, const Color(0xFF12141D)),
          ),
        ],
      ),
    );
  }
}
