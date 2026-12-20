import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/messages.dart';
import '../../core/ui/tokens.dart';
import '../../core/users/user_cache.dart';
import '../../core/widgets/message_composer.dart';
import 'thread_service.dart';

/// The replies under one channel message.
class ThreadScreen extends StatefulWidget {
  final String channelId;
  final String messageId;
  final String authorId;
  final String authorName;
  final String text;
  final bool solved;

  const ThreadScreen({
    super.key,
    required this.channelId,
    required this.messageId,
    required this.authorId,
    required this.authorName,
    required this.text,
    this.solved = false,
  });

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final _service = ThreadService();
  final _me = FirebaseAuth.instance.currentUser!.uid;
  late final _replies = _service.replies(widget.channelId, widget.messageId);
  late bool _solved = widget.solved;

  bool get _asker => widget.authorId == _me;

  Future<void> _toggleSolved() async {
    final next = !_solved;
    setState(() => _solved = next);
    try {
      await _service.setSolved(
        widget.channelId,
        widget.messageId,
        solved: next,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _solved = !next);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update: $e')));
    }
  }

  Future<void> _send(String text) async {
    final user = await UserCache.instance.get(_me);
    await _service.reply(
      channelId: widget.channelId,
      messageId: widget.messageId,
      senderId: _me,
      senderName:
          user?['name'] as String? ?? user?['username'] as String? ?? '',
      text: text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        title: Text(
          context.tr('Thread'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          if (_asker)
            TextButton.icon(
              onPressed: _toggleSolved,
              icon: Icon(
                _solved ? LucideIcons.circleCheck : LucideIcons.circle,
                size: 18,
              ),
              label: Text(context.tr(_solved ? 'Solved' : 'Mark as solved')),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Reply>>(
              stream: _replies,
              builder: (context, snapshot) {
                final replies = snapshot.data ?? const <Reply>[];
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    MessageBubble(
                      mine: widget.authorId == _me,
                      text: widget.text,
                      sender: widget.authorId == _me ? null : widget.authorName,
                    ),
                    if (_solved)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppTag(context.tr('Solved')),
                        ),
                      ),
                    Divider(color: c.divider, height: 24),
                    if (snapshot.hasError)
                      Text('Could not load replies: ${snapshot.error}')
                    else if (!snapshot.hasData)
                      const Center(child: CircularProgressIndicator())
                    else if (replies.isEmpty)
                      Center(
                        child: Text(
                          'No replies yet',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    for (final reply in replies)
                      MessageBubble(
                        mine: reply.senderId == _me,
                        text: reply.text,
                        time: clockTime(reply.time),
                        sender: reply.senderId == _me ? null : reply.senderName,
                      ),
                  ],
                );
              },
            ),
          ),
          MessageComposer(
            hint: context.tr('Reply'),
            textOnly: true,
            onSendText: _send,
          ),
        ],
      ),
    );
  }
}
