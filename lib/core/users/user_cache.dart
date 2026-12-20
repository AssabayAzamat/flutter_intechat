import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

typedef UserData = Map<String, dynamic>;

/// One live subscription per user profile, shared by every widget that shows
/// that person. A chat with 200 messages from two people costs two listeners.
class UserCache {
  UserCache(this._firestore);

  static UserCache? _instance;
  static UserCache get instance =>
      _instance ??= UserCache(FirebaseFirestore.instance);

  @visibleForTesting
  static set instance(UserCache value) => _instance = value;

  final FirebaseFirestore _firestore;
  final _values = <String, ValueNotifier<UserData?>>{};
  final _subscriptions = <String, StreamSubscription<Object?>>{};

  DocumentReference<UserData> _doc(String userId) =>
      _firestore.collection('users').doc(userId);

  ValueListenable<UserData?> watch(String userId) {
    return _values.putIfAbsent(userId, () {
      final value = ValueNotifier<UserData?>(null);
      _subscriptions[userId] = _doc(userId).snapshots().listen(
        (doc) => value.value = doc.data(),
        onError: (Object e) => debugPrint('Profile $userId: $e'),
      );
      return value;
    });
  }

  /// The profile without another read when it is already being watched.
  Future<UserData?> get(String userId) async {
    final known = _values[userId]?.value;
    if (known != null) return known;
    watch(userId);
    return (await _doc(userId).get()).data();
  }

  /// Call on sign-out: the next account must not inherit these listeners.
  void clear() {
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _values.clear();
  }
}

/// Rebuilds when the profile of [userId] changes. `data` is null until loaded.
class UserBuilder extends StatelessWidget {
  final String userId;
  final Widget Function(BuildContext context, UserData? data) builder;

  const UserBuilder({super.key, required this.userId, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: UserCache.instance.watch(userId),
      builder: (context, data, _) => builder(context, data),
    );
  }
}
