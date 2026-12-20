import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/media/attachment.dart';
import '../../core/media/attachment_view.dart';
import '../../core/media/upload_service.dart';
import '../../core/widgets/message_composer.dart';
import '../presence/presence.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'group_info_screen.dart';
import 'models/chat_model.dart';
import 'data/message_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhotoUrl;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhotoUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final MessageService _messageService = MessageService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late final bool _isGroup = widget.otherUserId.isEmpty;
  late final Stream<List<ChatMessage>> _messages = _messageService
      .getMessagesStream(widget.chatId);
  late final StreamSubscription<int> _unread;

  @override
  void initState() {
    super.initState();
    // Clear the counter while this chat is the screen being looked at.
    _unread = _messageService.unreadStream(widget.chatId).listen((count) {
      if (count > 0 &&
          mounted &&
          (ModalRoute.of(context)?.isCurrent ?? false)) {
        _messageService.markRead(widget.chatId);
      }
    });
  }

  @override
  void dispose() {
    _unread.cancel();
    super.dispose();
  }

  Future<void> _sendText(String text) =>
      _messageService.sendMessage(chatId: widget.chatId, text: text);

  Future<void> _sendAttachment(PickedAttachment file) async {
    final attachment = await UploadService.upload(
      'chats/${widget.chatId}',
      file,
    );
    await _messageService.sendMessage(
      chatId: widget.chatId,
      attachment: attachment,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            if (_isGroup)
              CircleAvatar(
                radius: 20,
                backgroundImage: widget.otherUserPhotoUrl.isNotEmpty
                    ? NetworkImage(widget.otherUserPhotoUrl)
                    : null,
                child: widget.otherUserPhotoUrl.isEmpty
                    ? const Icon(Icons.group, size: 20)
                    : null,
              )
            else
              _UserAvatar(
                userId: widget.otherUserId,
                fallbackUrl: widget.otherUserPhotoUrl,
                radius: 20,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (_isGroup) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            GroupInfoScreen(chatId: widget.chatId),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfileScreen(
                          userId: widget.otherUserId,
                          userName: widget.otherUserName,
                          photoUrl: widget.otherUserPhotoUrl,
                        ),
                      ),
                    );
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isGroup
                          ? widget.otherUserName
                          : (widget.otherUserName.isNotEmpty
                                ? widget.otherUserName
                                : 'Unknown'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_isGroup)
                      const Text(
                        'Group Chat',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      )
                    else
                      PresenceText(userId: widget.otherUserId),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list with StreamBuilder
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF2196F3)),
                  );
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Send a message to start the conversation',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true, // Show newest at bottom
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == _currentUserId;

                    return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            mainAxisAlignment: isMe
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (!isMe) ...[
                                CircleAvatar(
                                  radius: 14,
                                  child: _UserAvatar(
                                    userId: msg.senderId,
                                    fallbackUrl: msg.senderPhoto.isNotEmpty
                                        ? msg.senderPhoto
                                        : (widget
                                                      .otherUserPhotoUrl
                                                      .isNotEmpty &&
                                                  !_isGroup
                                              ? widget.otherUserPhotoUrl
                                              : ''),
                                    radius: 14,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(20),
                                      topRight: const Radius.circular(20),
                                      bottomLeft: isMe
                                          ? const Radius.circular(20)
                                          : const Radius.circular(4),
                                      bottomRight: isMe
                                          ? const Radius.circular(4)
                                          : const Radius.circular(20),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (_isGroup && !isMe)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 4,
                                          ),
                                          child:
                                              StreamBuilder<DocumentSnapshot>(
                                                stream: FirebaseFirestore
                                                    .instance
                                                    .collection('users')
                                                    .doc(msg.senderId)
                                                    .snapshots(),
                                                builder: (context, snapshot) {
                                                  final data =
                                                      snapshot.data?.data()
                                                          as Map<
                                                            String,
                                                            dynamic
                                                          >?;
                                                  final name =
                                                      data?['name'] ??
                                                      msg.senderName ??
                                                      'Unknown';
                                                  return Text(
                                                    name,
                                                    style: TextStyle(
                                                      color: Theme.of(
                                                        context,
                                                      ).colorScheme.primary,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  );
                                                },
                                              ),
                                        ),
                                      if (msg.attachment != null)
                                        AttachmentView(
                                          attachment: msg.attachment!,
                                        ),
                                      if (msg.text.isNotEmpty)
                                        Text(
                                          msg.text,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                color: isMe
                                                    ? Theme.of(
                                                        context,
                                                      ).colorScheme.onPrimary
                                                    : Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ),
          MessageComposer(
            hint: 'Type a message...',
            onSendText: _sendText,
            onSendAttachment: _sendAttachment,
          ),
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final String userId;
  final String fallbackUrl;
  final double radius;

  const _UserAvatar({
    required this.userId,
    required this.fallbackUrl,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: fallbackUrl.isNotEmpty
            ? NetworkImage(fallbackUrl)
            : const NetworkImage('https://i.pravatar.cc/150?img=default')
                  as ImageProvider,
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final photoUrl = data?['photoUrl'] as String?;
        final name = data?['name'] as String? ?? 'User';

        final effectiveUrl = (photoUrl != null && photoUrl.isNotEmpty)
            ? photoUrl
            : fallbackUrl;

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserProfileScreen(
                  userId: userId,
                  userName: name,
                  photoUrl: effectiveUrl,
                ),
              ),
            );
          },
          child: CircleAvatar(
            radius: radius,
            backgroundImage: effectiveUrl.isNotEmpty
                ? NetworkImage(effectiveUrl)
                : NetworkImage(
                        'https://i.pravatar.cc/150?img=${name.hashCode % 70}',
                      )
                      as ImageProvider,
          ),
        );
      },
    );
  }
}
