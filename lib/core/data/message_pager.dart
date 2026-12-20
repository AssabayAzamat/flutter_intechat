import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

typedef MessageDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

/// Loads a message history newest first: a live window over the latest page,
/// older pages fetched once on demand. Messages are never edited, so older
/// pages need no listener.
class MessagePager extends ChangeNotifier {
  MessagePager(
    CollectionReference<Map<String, dynamic>> messages, {
    this.pageSize = 40,
    this.onNewest,
  }) : _query = messages.orderBy('timestamp', descending: true);

  final Query<Map<String, dynamic>> _query;
  final int pageSize;

  /// Called when the newest message changes, including the first load.
  final VoidCallback? onNewest;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  List<MessageDoc> _live = [];
  final List<MessageDoc> _older = [];
  MessageDoc? _cursor;
  String? _newestId;
  bool _disposed = false;

  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMore = false;
  Object? error;

  List<MessageDoc> get docs => [..._live, ..._older];

  Future<void> start() async {
    try {
      final first = await _query.limit(pageSize).get();
      if (_disposed) return;
      var live = _query;
      if (first.docs.length == pageSize) {
        // Everything from the oldest loaded message up to whatever arrives.
        _cursor = first.docs.last;
        hasMore = true;
        live = _query.endAtDocument(_cursor!);
      }
      _subscription = live.snapshots().listen((snapshot) {
        _live = snapshot.docs;
        isLoading = false;
        final newest = _live.isEmpty ? null : _live.first.id;
        if (newest != _newestId) {
          _newestId = newest;
          onNewest?.call();
        }
        _notify();
      }, onError: _fail);
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (!hasMore || isLoadingMore || cursor == null) return;
    isLoadingMore = true;
    _notify();
    try {
      final page = await _query
          .startAfterDocument(cursor)
          .limit(pageSize)
          .get();
      if (_disposed) return;
      _older.addAll(page.docs);
      if (page.docs.isNotEmpty) _cursor = page.docs.last;
      hasMore = page.docs.length == pageSize;
    } catch (e) {
      // Keep what is shown; scrolling again retries.
      debugPrint('Older messages: $e');
    }
    isLoadingMore = false;
    _notify();
  }

  void _fail(Object e) {
    error = e;
    isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
