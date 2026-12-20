import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import 'presence_service.dart';

const _heartbeat = Duration(seconds: 60);

/// A user counts as online while their heartbeat is fresh.
bool isOnline(Object? lastActiveAt, DateTime now) =>
    lastActiveAt is Timestamp &&
    presenceLabel(lastActiveAt.toDate(), now) == 'Online';

String presenceLabel(DateTime? lastActive, DateTime now) {
  if (lastActive == null) return 'Offline';
  final idle = now.difference(lastActive);
  if (idle < _heartbeat * 2) return 'Online';
  if (idle.inHours < 1) return 'Last seen ${idle.inMinutes}m ago';
  if (idle.inDays < 1) return 'Last seen ${idle.inHours}h ago';
  return 'Last seen ${idle.inDays}d ago';
}

/// Sends the heartbeat while the app is in the foreground.
class PresenceTracker extends StatefulWidget {
  final Widget child;

  const PresenceTracker({super.key, required this.child});

  @override
  State<PresenceTracker> createState() => _PresenceTrackerState();
}

class _PresenceTrackerState extends State<PresenceTracker>
    with WidgetsBindingObserver {
  final _service = PresenceService();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
    _service.backfillSearchName();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _timer?.cancel();
    }
  }

  void _start() {
    _timer?.cancel();
    _service.beat();
    _timer = Timer.periodic(_heartbeat, (_) => _service.beat());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Live "Online" / "Last seen" line for one user.
class PresenceText extends StatefulWidget {
  final String userId;

  const PresenceText({super.key, required this.userId});

  @override
  State<PresenceText> createState() => _PresenceTextState();
}

class _PresenceTextState extends State<PresenceText> {
  late final Timer _refresh;

  @override
  void initState() {
    super.initState();
    // The label ages even when the document does not change.
    _refresh = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _refresh.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UserBuilder(
      userId: widget.userId,
      builder: (context, data) {
        final lastActive = data?['lastActiveAt'] as Timestamp?;
        final label = presenceLabel(lastActive?.toDate(), DateTime.now());
        final online = label == 'Online';
        final c = context.colors;
        final color = online ? c.successText : c.textMuted;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (online) ...[
              Icon(Icons.circle, size: 8, color: c.success),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.body(
                  12.5,
                  weight: FontWeight.w600,
                ).copyWith(color: color),
              ),
            ),
          ],
        );
      },
    );
  }
}
