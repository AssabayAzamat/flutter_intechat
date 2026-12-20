import 'package:flutter/material.dart';

import '../data/message_pager.dart';

/// Newest-at-the-bottom list that asks the pager for history while scrolling up.
class MessageList extends StatefulWidget {
  final MessagePager pager;
  final String currentUserId;
  final EdgeInsets padding;
  final Widget empty;

  /// [older] is the message just before [doc], for day separators.
  final Widget Function(BuildContext context, MessageDoc doc, MessageDoc? older)
  itemBuilder;

  const MessageList({
    super.key,
    required this.pager,
    required this.currentUserId,
    required this.empty,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<MessageList> {
  final _scroll = ScrollController();
  String? _newestId;

  MessagePager get pager => widget.pager;

  @override
  void initState() {
    super.initState();
    pager.addListener(_followOwnMessage);
  }

  @override
  void dispose() {
    pager.removeListener(_followOwnMessage);
    _scroll.dispose();
    super.dispose();
  }

  // Sending while reading history returns to the bottom; other people's
  // messages leave the reader where they are.
  void _followOwnMessage() {
    final newest = pager.docs.firstOrNull;
    if (newest == null || newest.id == _newestId) return;
    _newestId = newest.id;
    if (newest.data()['senderId'] == widget.currentUserId &&
        _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: pager,
      builder: (context, _) {
        if (pager.error != null) {
          return const Center(child: Text('Error loading messages'));
        }
        if (pager.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = pager.docs;
        if (docs.isEmpty) return widget.empty;
        // Keys keep a bubble's state (a playing voice message) on its own
        // message when new ones shift the indexes.
        final indexes = {for (final (i, doc) in docs.indexed) doc.id: i};
        return NotificationListener<ScrollNotification>(
          onNotification: (scroll) {
            if (scroll.metrics.extentAfter < 400) pager.loadMore();
            return false;
          },
          child: ListView.builder(
            controller: _scroll,
            reverse: true,
            padding: widget.padding,
            itemCount: docs.length + (pager.isLoadingMore ? 1 : 0),
            findChildIndexCallback: (key) =>
                indexes[(key as ValueKey<String>).value],
            itemBuilder: (context, index) {
              if (index == docs.length) {
                return const Padding(
                  key: ValueKey('loading'),
                  padding: EdgeInsets.all(8),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return KeyedSubtree(
                key: ValueKey(docs[index].id),
                child: widget.itemBuilder(
                  context,
                  docs[index],
                  index + 1 < docs.length ? docs[index + 1] : null,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
