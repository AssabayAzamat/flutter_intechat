import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/data/message_pager.dart';
import '../../../core/feature_flags.dart';
import '../../../core/l10n.dart';
import '../../../core/media/attachment.dart';
import '../../../core/ui/chips.dart';
import '../../../core/media/attachment_view.dart';
import '../../../core/media/upload_service.dart';
import '../../../core/ui/messages.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../../core/widgets/message_composer.dart';
import '../../../core/widgets/message_list.dart';
import '../../presence/user_avatar.dart';
import '../../profile/user_profile_screen.dart';
import '../../threads/thread_screen.dart';
import '../../threads/thread_service.dart';
import '../data/channel_service.dart';
import '../models/channel_model.dart';

class ChannelChatScreen extends StatefulWidget {
  final Channel channel;

  const ChannelChatScreen({super.key, required this.channel});

  @override
  State<ChannelChatScreen> createState() => _ChannelChatScreenState();
}

class _ChannelChatScreenState extends State<ChannelChatScreen> {
  final ChannelService _channels = ChannelService();
  final _userId = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final MessagePager _pager = MessagePager(
    _channels.messages(widget.channel.id),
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

  PreferredSizeWidget _appBar(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final channel = widget.channel;
    final canGoBack = Navigator.canPop(context);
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
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: '#',
              style: AppType.mono(
                20,
                height: 1.2,
                weight: FontWeight.w700,
              ).copyWith(color: c.textFaint),
              children: [TextSpan(text: channel.name, style: text.titleLarge)],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${channel.memberCount} '
            '${channel.memberCount == 1 ? 'member' : 'members'}',
            style: text.bodySmall,
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: c.divider),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('#', style: AppType.mono(48).copyWith(color: c.textFaint)),
            const SizedBox(height: 12),
            Text('Welcome to #${widget.channel.name}', style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              widget.channel.description,
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            Text('Be the first to send a message!', style: text.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context, MessageDoc doc, MessageDoc? older) {
    final data = doc.data();
    final senderId = data['senderId'] as String? ?? '';
    final senderName = data['senderName'] as String? ?? '';
    final text = data['text'] as String? ?? '';
    final time = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
    final previous = (older?.data()['timestamp'] as Timestamp?)?.toDate();
    final attachment = Attachment.fromMessage(data);
    final mine = senderId == _userId;

    return Column(
      children: [
        if (previous == null || !sameDay(previous, time))
          DateChip(dayLabel(time, DateTime.now())),
        MessageBubble(
          mine: mine,
          text: text,
          time: clockTime(time),
          sender: mine ? null : senderName,
          leading: mine
              ? null
              : UserAvatar(
                  userId: senderId,
                  name: senderName,
                  size: 32,
                  presence: false,
                  onTap: () => _openProfile(senderId),
                ),
          bare: attachment != null && hasOwnSurface(attachment) && text.isEmpty,
          attachment: attachment == null
              ? null
              : AttachmentView(attachment: attachment, mine: mine),
        ),
        if (kEnableThreads) _threadRow(doc, mine),
      ],
    );
  }

  Widget _threadRow(MessageDoc doc, bool mine) {
    final data = doc.data();
    final count = (data['replyCount'] as num? ?? 0).toInt();
    final solved = data['solved'] == true;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(left: mine ? 0 : 40, bottom: 6),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ThreadScreen(
                    channelId: widget.channel.id,
                    messageId: doc.id,
                    authorId: data['senderId'] as String? ?? '',
                    authorName: data['senderName'] as String? ?? '',
                    text: data['text'] as String? ?? '',
                    solved: solved,
                  ),
                ),
              ),
              icon: const Icon(LucideIcons.cornerDownRight, size: 16),
              label: Text(replyLabel(count)),
            ),
            if (solved) AppTag(context.tr('Solved')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: _appBar(context),
      body: Column(
        children: [
          Expanded(
            child: MessageList(
              pager: _pager,
              currentUserId: _userId,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              empty: _empty(context),
              itemBuilder: _message,
            ),
          ),
          MessageComposer(
            hint: 'Message #${widget.channel.name}',
            onSendText: _sendText,
            onSendAttachment: _sendAttachment,
          ),
        ],
      ),
    );
  }
}
