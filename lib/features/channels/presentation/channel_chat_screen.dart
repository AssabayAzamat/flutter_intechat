import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/media/attachment.dart';
import '../../../core/media/attachment_view.dart';
import '../../../core/media/upload_service.dart';
import '../../../core/widgets/message_composer.dart';
import '../../../core/data/message_pager.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/message_list.dart';
import '../../settings/presentation/profile_screen.dart';
import '../models/channel_model.dart';
import '../data/channel_service.dart';

class ChannelChatScreen extends StatefulWidget {
  final Channel channel;

  const ChannelChatScreen({super.key, required this.channel});

  @override
  State<ChannelChatScreen> createState() => _ChannelChatScreenState();
}

class _ChannelChatScreenState extends State<ChannelChatScreen> {
  final ChannelService _channels = ChannelService();
  late final MessagePager _pager = MessagePager(
    FirebaseFirestore.instance
        .collection('channels')
        .doc(widget.channel.id)
        .collection('messages'),
    // Read while visible: on open and on every new message.
    onNewest: () {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _channels.markRead(widget.channel.id);
      }
    },
  );

  @override
  void initState() {
    super.initState();
    _pager.start();
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _sendText(String text) =>
      _channels.sendMessage(channelId: widget.channel.id, text: text);

  Future<void> _sendAttachment(PickedAttachment file) async {
    final attachment = await UploadService.upload(
      'channels/${widget.channel.id}',
      file,
    );
    await _channels.sendMessage(
      channelId: widget.channel.id,
      attachment: attachment,
    );
  }

  void _openProfile(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(userId: userId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: widget.channel.color,
        title: Row(
          children: [
            Text(
              widget.channel.iconEmoji,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.channel.displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.channel.memberCount} members',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: MessageList(
              pager: _pager,
              currentUserId: userId,
              empty: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.channel.iconEmoji,
                      style: const TextStyle(fontSize: 64),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Welcome to ${widget.channel.displayName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.channel.description,
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Be the first to send a message!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              itemBuilder: (context, doc) {
                final message = doc.data();
                final senderId = message['senderId'] as String;
                final senderName = message['senderName'] as String;
                final text = message['text'] as String?;
                final timestamp = message['timestamp'] as Timestamp?;
                final type = message['type'] as String? ?? 'text';
                final attachment = Attachment.fromMessage(message);
                final isMe = senderId == userId;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe) ...[
                        LiveAvatar(
                          userId: senderId,
                          name: senderName,
                          radius: 16,
                          onTap: () => _openProfile(senderId),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (!isMe)
                              GestureDetector(
                                onTap: () => _openProfile(senderId),
                                child: Text(
                                  senderName,
                                  style: TextStyle(
                                    color: widget.channel.color,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            if (attachment != null)
                              AttachmentView(attachment: attachment),
                            if (type == 'text' || (text ?? '').isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? const Color(0xFF2196F3)
                                      : const Color(0xFF1E293B),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  text ?? '',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            if (timestamp != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _formatTime(timestamp.toDate()),
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          MessageComposer(
            hint: 'Message ${widget.channel.displayName}',
            onSendText: _sendText,
            onSendAttachment: _sendAttachment,
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }
}
