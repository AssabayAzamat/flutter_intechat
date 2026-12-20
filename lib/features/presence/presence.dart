import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _heartbeat = Duration(seconds: 60);

/// A user counts as online while their heartbeat is fresh.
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
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
    _backfillSearchName();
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

  DocumentReference<Map<String, dynamic>>? get _me {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  void _start() {
    _timer?.cancel();
    _beat();
    _timer = Timer.periodic(_heartbeat, (_) => _beat());
  }

  // Best effort: a failed heartbeat must never interrupt the user.
  Future<void> _beat() async {
    try {
      await _me?.update({'lastActiveAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Presence update failed: $e');
    }
  }

  // Accounts created before name search need the lowercase copy.
  Future<void> _backfillSearchName() async {
    try {
      final data = (await _me?.get())?.data();
      final name = data?['name'] as String?;
      if (name != null && data?['nameLower'] != name.toLowerCase()) {
        await _me?.update({'nameLower': name.toLowerCase()});
      }
    } catch (e) {
      debugPrint('Search name update failed: $e');
    }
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
  late final _user = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.userId)
      .snapshots();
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
    return StreamBuilder(
      stream: _user,
      builder: (context, snapshot) {
        final lastActive = snapshot.data?.data()?['lastActiveAt'] as Timestamp?;
        final label = presenceLabel(lastActive?.toDate(), DateTime.now());
        return Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: label == 'Online' ? Colors.green : Colors.grey,
            fontWeight: FontWeight.w600,
          ),
        );
      },
    );
  }
}
