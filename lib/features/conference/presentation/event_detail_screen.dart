import '../../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/avatar.dart';
import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/events.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../../core/users/user_cache.dart';
import '../../profile/user_profile_screen.dart';
import '../data/conference_service.dart';
import '../event_logic.dart';
import '../models/conference_model.dart';
import 'create_conference_screen.dart';

/// One event: when, where, who hosts it and who is going.
class EventDetailScreen extends StatefulWidget {
  /// Shown at once; the live copy replaces it as soon as it arrives.
  final CommunityConference event;

  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _service = ConferenceService();
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final _stream = _service.watch(widget.event.id);
  bool _busy = false;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(Uri uri, String failure) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _say(failure);
      }
    } catch (e) {
      _say('$failure: $e');
    }
  }

  Future<void> _toggleGoing(CommunityConference event) async {
    setState(() => _busy = true);
    try {
      await _service.toggleInterest(event.id);
    } catch (e) {
      _say('Could not update your schedule: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(CommunityConference event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete event'),
        content: const Text(
          'Are you sure you want to delete this event? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.dangerText,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    try {
      await _service.deleteConference(event.id);
      navigator.pop();
    } catch (e) {
      _say('Error deleting event: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CommunityConference?>(
      stream: _stream,
      initialData: widget.event,
      builder: (context, snapshot) {
        final event = snapshot.data;
        // Deleted while the page was open.
        if (event == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: LucideIcons.calendarX,
              message: 'This event was deleted',
            ),
          );
        }
        return _page(context, event);
      },
    );
  }

  Widget _page(BuildContext context, CommunityConference event) {
    final c = context.colors;
    final now = DateTime.now();
    final phase = phaseOf(event, now);
    final going = event.interestedUserIds.contains(_me);
    final isHost = event.hostId == _me && _me.isNotEmpty;

    return Scaffold(
      backgroundColor: c.background,
      bottomNavigationBar: _bottomBar(context, event, phase, going),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(context, event, phase, isHost),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _info(context, event, now),
                    if (event.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const SectionLabel('About'),
                      const SizedBox(height: 8),
                      AppCard(
                        child: Text(
                          event.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _going(context, event),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    CommunityConference event,
    EventPhase phase,
    bool isHost,
  ) {
    final c = context.colors;
    Widget round(Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: child,
    );

    return Container(
      color: c.primary,
      child: Stack(
        children: [
          // Soft shapes on the right, away from the title.
          Positioned(
            right: -40,
            top: -30,
            child: ExcludeSemantics(
              child: Transform.rotate(
                angle: 0.3,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(44),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      round(
                        IconButton(
                          tooltip: 'Back',
                          color: AppColors.onFill,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(LucideIcons.chevronLeft),
                        ),
                      ),
                      const Spacer(),
                      if (isHost)
                        round(
                          PopupMenuButton<String>(
                            tooltip: 'Manage event',
                            iconColor: AppColors.onFill,
                            icon: const Icon(LucideIcons.ellipsis),
                            onSelected: (value) {
                              if (value == 'delete') {
                                _delete(event);
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CreateConferenceScreen(
                                      conference: event,
                                    ),
                                  ),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit event'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Delete event',
                                  style: TextStyle(color: c.dangerText),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 56, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (phase == EventPhase.live) const LiveBadge(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.tag,
                                ),
                              ),
                              child: Text(
                                event.category,
                                style: AppType.mono(
                                  12,
                                  height: 1.3,
                                  weight: FontWeight.w500,
                                ).copyWith(color: AppColors.onFill),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          header: true,
                          child: Text(
                            event.title,
                            style: AppType.heading(
                              26,
                              height: 1.2,
                            ).copyWith(color: AppColors.onFill),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(BuildContext context, CommunityConference event, DateTime now) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final phase = phaseOf(event, now);

    Widget row(Widget leading, Widget body) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: 54, child: Center(child: leading)),
          const SizedBox(width: 14),
          Expanded(child: body),
        ],
      ),
    );

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          row(
            EventDateBlock(
              date: event.startTime,
              starred: event.interestedUserIds.contains(_me),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateFormat('EEEE, HH:mm').format(event.startTime)}'
                  '–${DateFormat('HH:mm').format(event.end)}',
                  style: text.titleSmall,
                ),
                Text(
                  'Your time · ${relativeStart(event.startTime, now)}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          row(
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: platformColor(event.platform),
                shape: BoxShape.circle,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.platform, style: text.titleSmall),
                Text(
                  phase == EventPhase.past
                      ? 'This event has ended'
                      : 'Opens in your browser',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          row(
            AppAvatar(name: event.hostName, seed: event.hostId, size: 44),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.hostName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      Text('Host', style: text.bodySmall),
                    ],
                  ),
                ),
                if (event.hostId.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(userId: event.hostId),
                      ),
                    ),
                    child: const Text('Profile'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _going(BuildContext context, CommunityConference event) {
    final text = Theme.of(context).textTheme;
    final ids = event.interestedUserIds;
    final shown = ids.take(5).toList();
    final profiles = [for (final id in shown) UserCache.instance.watch(id)];

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              ids.isEmpty ? 'Be the first to go' : '${ids.length} going',
              style: text.titleSmall,
            ),
          ),
          if (shown.isNotEmpty)
            ListenableBuilder(
              listenable: Listenable.merge(profiles),
              builder: (context, _) => StackedAvatars(
                people: [
                  for (final (i, id) in shown.indexed)
                    (
                      name: profiles[i].value?['name'] as String? ?? '',
                      seed: id,
                      photoUrl: profiles[i].value?['photoUrl'] as String? ?? '',
                    ),
                ],
                extra: ids.length - shown.length,
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar(
    BuildContext context,
    CommunityConference event,
    EventPhase phase,
    bool going,
  ) {
    final c = context.colors;
    final Widget main;
    if (phase == EventPhase.live) {
      main = AppButton(
        label: 'Join now',
        kind: AppButtonKind.live,
        icon: LucideIcons.video,
        expand: true,
        onPressed: event.meetingLink.isEmpty
            ? null
            : () => _open(
                Uri.parse(event.meetingLink),
                'Could not open the meeting link',
              ),
      );
    } else if (phase == EventPhase.past) {
      main = const AppButton(
        label: 'Event ended',
        expand: true,
        onPressed: null,
      );
    } else {
      main = AppButton(
        label: going ? "You're going" : "I'm going",
        kind: going ? AppButtonKind.soft : AppButtonKind.primary,
        icon: going ? LucideIcons.check : LucideIcons.star,
        expand: true,
        loading: _busy,
        onPressed: () => _toggleGoing(event),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                AppIconButton(
                  icon: LucideIcons.calendarPlus,
                  label: 'Add to calendar',
                  onPressed: () =>
                      _open(calendarUrl(event), 'Could not open the calendar'),
                ),
                const SizedBox(width: 12),
                Expanded(child: main),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
