import '../calls/call_screen.dart';
import '../lounges/lounge_service.dart';
import 'dart:async';
import '../../core/feature_flags.dart';
import 'receipts.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/data/message_pager.dart';
import '../../core/media/attachment.dart';
import '../../core/media/attachment_view.dart';
import '../../core/media/upload_service.dart';
import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/messages.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/message_composer.dart';
import '../../core/widgets/message_list.dart';
import '../presence/presence.dart';
import '../presence/user_avatar.dart';
import '../profile/user_profile_screen.dart';
import 'data/message_service.dart';
import 'group_info_screen.dart';
import 'models/chat_model.dart';

/// A direct chat, or a group when [otherUserId] is empty.
class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhotoUrl;

  /// Shown next to the chat list: no back button.
  final bool embedded;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhotoUrl,
    this.embedded = false,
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
  StreamSubscription<
    ({Map<String, DateTime> readAt, Map<String, DateTime> typing})
  >?
  _receipts;
  Timer? _typingClear;
  DateTime? _lastTypingSent;
  DateTime? _otherReadAt;
  bool _otherTyping = false;
  bool _callsReady = false;

  @override
  void initState() {
    super.initState();
    _pager.start();
    if (kEnableInAppCalls && !_isGroup) {
      LiveKitApi.isConfigured().then((ok) {
        if (ok && mounted) setState(() => _callsReady = true);
      });
    }
    if (kEnableReceipts && !_isGroup) {
      _receipts = _messageService.receiptStream(widget.chatId).listen((r) {
        if (!mounted) return;
        final typing = isTyping(r.typing[widget.otherUserId], DateTime.now());
        setState(() {
          _otherReadAt = r.readAt[widget.otherUserId];
          _otherTyping = typing;
        });
        // "Typing" lapses by itself, without another write.
        _typingClear?.cancel();
        if (typing) {
          _typingClear = Timer(typingWindow, () {
            if (mounted) setState(() => _otherTyping = false);
          });
        }
      }, onError: (Object e) => debugPrint('Receipts: $e'));
    }
    _chat = _messageService.chatStream(widget.chatId).listen(
      (chat) {
        if (mounted) setState(() => _participants = chat.participants);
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
    _receipts?.cancel();
    _typingClear?.cancel();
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

  void _openHeader() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _isGroup
            ? GroupInfoScreen(chatId: widget.chatId)
            : UserProfileScreen(
                userId: widget.otherUserId,
                userName: widget.otherUserName,
                photoUrl: widget.otherUserPhotoUrl,
              ),
      ),
    );
  }

  void _openProfile(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(userId: userId)),
    );
  }

  PreferredSizeWidget _appBar(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final canGoBack = !widget.embedded && Navigator.canPop(context);
    final members = _participants?.length;

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: canGoBack ? 0 : 16,
      leading: canGoBack
          ? IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(LucideIcons.chevronLeft),
            )
          : null,
      title: InkWell(
        onTap: _openHeader,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: Row(
          children: [
            if (_isGroup)
              AppAvatar(
                name: widget.otherUserName,
                photoUrl: widget.otherUserPhotoUrl,
                size: 40,
                ink: true,
                icon: LucideIcons.users,
              )
            else
              UserAvatar(
                userId: widget.otherUserId,
                name: widget.otherUserName,
                photoUrl: widget.otherUserPhotoUrl,
                size: 40,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName.isEmpty
                        ? 'Unknown'
                        : widget.otherUserName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  if (_isGroup)
                    Text(
                      members == null ? 'Group' : 'Group · $members members',
                      style: text.bodySmall,
                    )
                  else
                    _otherTyping
                        ? Text(
                            'typing…',
                            style: text.bodySmall?.copyWith(color: c.link),
                          )
                        : PresenceText(userId: widget.otherUserId),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (!_isGroup && kEnableInAppCalls && _callsReady) ...[
          AppIconButton(
            icon: LucideIcons.phone,
            label: 'Call',
            onPressed: () => placeCall(
              context,
              otherUserId: widget.otherUserId,
              video: false,
            ),
          ),
          const SizedBox(width: 8),
          AppIconButton(
            icon: LucideIcons.video,
            label: 'Video call',
            onPressed: () => placeCall(
              context,
              otherUserId: widget.otherUserId,
              video: true,
            ),
          ),
        ],
        if (_isGroup)
          AppIconButton(
            icon: LucideIcons.info,
            label: 'Group info',
            onPressed: _openHeader,
          ),
        const SizedBox(width: 12),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: c.divider),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.messageCircle, size: 44, color: c.textFaint),
            const SizedBox(height: 12),
            Text(
              'No messages yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Send a message to start the conversation',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context, MessageDoc doc, MessageDoc? older) {
    final msg = ChatMessage.fromMap(doc.data(), doc.id);
    final mine = msg.senderId == _currentUserId;
    final prevTime = older == null
        ? null
        : ChatMessage.fromMap(older.data(), older.id).timestamp;
    final newDay = prevTime == null || !sameDay(prevTime, msg.timestamp);
    final attachment = msg.attachment;

    final Widget content;
    if (msg.senderId == 'system') {
      content = SystemNote(msg.text);
    } else {
      content = MessageBubble(
        mine: mine,
        text: msg.text,
        time: clockTime(msg.timestamp),
        read: kEnableReceipts && !_isGroup && mine
            ? readBy(msg.timestamp, _otherReadAt)
            : null,
        sender: _isGroup && !mine ? msg.senderName : null,
        leading: _isGroup && !mine
            ? UserAvatar(
                userId: msg.senderId,
                name: msg.senderName,
                photoUrl: msg.senderPhoto,
                size: 32,
                presence: false,
                onTap: () => _openProfile(msg.senderId),
              )
            : null,
        bare:
            attachment != null && hasOwnSurface(attachment) && msg.text.isEmpty,
        attachment: attachment == null
            ? null
            : AttachmentView(attachment: attachment, mine: mine),
      );
    }

    return Column(
      children: [
        if (newDay) DateChip(dayLabel(msg.timestamp, DateTime.now())),
        content,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      // Conversations lie on the surface color so the bubbles show.
      backgroundColor: c.surface,
      appBar: _appBar(context),
      body: Column(
        children: [
          Expanded(
            child: MessageList(
              pager: _pager,
              currentUserId: _currentUserId,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              empty: _empty(context),
              itemBuilder: _message,
            ),
          ),
          MessageComposer(
            hint: _isGroup
                ? 'Message ${widget.otherUserName}'
                : 'Message ${widget.otherUserName.split(' ').first}',
            onSendText: _sendText,
            onTyping: kEnableReceipts && !_isGroup
                ? () {
                    final now = DateTime.now();
                    final last = _lastTypingSent;
                    if (last != null &&
                        now.difference(last) < const Duration(seconds: 3)) {
                      return;
                    }
                    _lastTypingSent = now;
                    _messageService.setTyping(widget.chatId);
                  }
                : null,
            onSendAttachment: _sendAttachment,
          ),
        ],
      ),
    );
  }
}
