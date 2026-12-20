import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/media/attachment.dart';
import '../../core/media/attachment_view.dart';
import '../../core/media/upload_service.dart';
import '../../core/widgets/message_composer.dart';
import '../presence/presence.dart';
import '../../core/data/message_pager.dart';
import '../../core/users/user_cache.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/message_list.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'group_info_screen.dart';
import 'models/chat_model.dart';
import 'data/message_service.dart';
import '../profile/user_profile_screen.dart';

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
  late final MessagePager _pager = MessagePager(
    _messageService.messages(widget.chatId),
  );
  late final StreamSubscription<ChatState> _chat;
  List<String>? _participants;

  @override
  void initState() {
    super.initState();
    _pager.start();
    _chat = _messageService.chatStream(widget.chatId).listen(
      (chat) {
        _participants = chat.participants;
        // Clear the counter while this chat is the screen being looked at.
        if (chat.unread > 0 &&
            mounted &&
            (ModalRoute.of(context)?.isCurrent ?? false)) {
          _messageService.markRead(widget.chatId);
        }
      },
      // Leaving or being removed from a group closes access to it.
      onError: (Object e) => debugPrint('Chat ${widget.chatId}: $e'),
    );
  }

  @override
  void dispose() {
    _chat.cancel();
    _pager.dispose();
    super.dispose();
  }

  Future<void> _sendText(String text) => _messageService.sendMessage(
    chatId: widget.chatId,
    text: text,
    participants: _participants,
  );

  Future<void> _sendAttachment(PickedAttachment file) async {
    final attachment = await UploadService.upload(
      'chats/${widget.chatId}',
      file,
    );
    await _messageService.sendMessage(
      chatId: widget.chatId,
      attachment: attachment,
      participants: _participants,
    );
  }

  void _openProfile(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(userId: userId)),
    );
  }

  Widget _emptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[600]),
        const SizedBox(height: 16),
        Text(
          'No messages yet',
          style: TextStyle(color: Colors.grey[400], fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          'Send a message to start the conversation',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
      ],
    ),
  );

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
              Avatar(
                name: widget.otherUserName,
                photoUrl: widget.otherUserPhotoUrl,
                icon: Icons.group,
              )
            else
              LiveAvatar(
                userId: widget.otherUserId,
                name: widget.otherUserName,
                photoUrl: widget.otherUserPhotoUrl,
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
          Expanded(
            child: MessageList(
              pager: _pager,
              currentUserId: _currentUserId,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              empty: _emptyState(),
              itemBuilder: (context, doc) {
                final msg = ChatMessage.fromMap(doc.data(), doc.id);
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
                        LiveAvatar(
                          userId: msg.senderId,
                          name: msg.senderName,
                          photoUrl: msg.senderPhoto,
                          radius: 14,
                          onTap: () => _openProfile(msg.senderId),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isGroup && !isMe)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: UserBuilder(
                                    userId: msg.senderId,
                                    builder: (context, data) => Text(
                                      data?['name'] ?? msg.senderName,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              if (msg.attachment != null)
                                AttachmentView(attachment: msg.attachment!),
                              if (msg.text.isNotEmpty)
                                Text(
                                  msg.text,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: isMe
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onPrimary
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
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
