import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/media/attachment.dart';

class ChatMessage {
  final String id;
  final String text;
  final String senderId;
  final DateTime timestamp;
  final bool read;
  final String senderName;
  final String senderPhoto;
  final Attachment? attachment;

  ChatMessage({
    required this.id,
    required this.text,
    required this.senderId,
    required this.timestamp,
    this.read = false,
    this.senderName = '',
    this.senderPhoto = '',
    this.attachment,
  });

  // Create from Firestore document
  factory ChatMessage.fromMap(Map<String, dynamic> map, String documentId) {
    return ChatMessage(
      id: documentId,
      text: map['text'] ?? '',
      senderId: map['senderId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: map['read'] ?? false,
      senderName: map['senderName'] ?? '',
      senderPhoto: map['senderPhoto'] ?? '',
      attachment: Attachment.fromMessage(map),
    );
  }

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'senderId': senderId,
      'timestamp': Timestamp.fromDate(timestamp),
      'read': read,
      'senderName': senderName,
      'senderPhoto': senderPhoto,
    };
  }

  // Helper to check if message is from current user
  bool isFromUser(String userId) => senderId == userId;
}

class ChatPreview {
  final String id;
  final String name;
  final String username;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String avatarUrl;
  final int unreadCount;
  final String otherUserId; // ID of the other participant (empty for groups)

  // Group chat fields
  final bool isGroup;
  final int? participantCount;
  final List<String>? participantIds;
  final bool? isAdmin;

  // Chat management fields
  final bool isPinned;
  final bool isMuted;

  ChatPreview({
    required this.id,
    required this.name,
    required this.username,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.avatarUrl,
    required this.otherUserId,
    this.unreadCount = 0,
    this.isGroup = false,
    this.participantCount,
    this.participantIds,
    this.isAdmin,
    this.isPinned = false,
    this.isMuted = false,
  });

  // Create from Firestore document
  factory ChatPreview.fromMap(
    Map<String, dynamic> map,
    String documentId,
    String currentUserId,
  ) {
    final isGroup = map['isGroup'] ?? false;
    final unread = (map['unread']?[currentUserId] as num? ?? 0).toInt();

    if (isGroup) {
      // Group chat
      final participants = List<String>.from(map['participants'] ?? []);
      final admins = List<String>.from(map['admins'] ?? []);

      final userSettings = map['userSettings'] as Map<String, dynamic>? ?? {};
      final mySettings =
          userSettings[currentUserId] as Map<String, dynamic>? ?? {};

      return ChatPreview(
        id: documentId,
        name: map['groupName'] ?? 'Unnamed Group',
        username: '${participants.length} participants',
        lastMessage: map['lastMessage'] ?? '',
        lastMessageTime:
            (map['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
        avatarUrl: map['groupIcon'] ?? '',
        otherUserId: '',
        unreadCount: unread,
        isGroup: true,
        participantCount: participants.length,
        participantIds: participants,
        isAdmin: admins.contains(currentUserId),
        isPinned: mySettings['isPinned'] ?? false,
        isMuted: mySettings['isMuted'] ?? false,
      );
    } else {
      // 1-on-1 chat
      final participants = List<String>.from(map['participants'] ?? []);
      final otherUserId = participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => '',
      );

      final participantDetails =
          map['participantDetails'] as Map<String, dynamic>? ?? {};
      final otherUserDetails =
          participantDetails[otherUserId] as Map<String, dynamic>? ?? {};

      final userSettings = map['userSettings'] as Map<String, dynamic>? ?? {};
      final mySettings =
          userSettings[currentUserId] as Map<String, dynamic>? ?? {};

      return ChatPreview(
        id: documentId,
        name: otherUserDetails['name'] ?? 'Unknown',
        username: otherUserDetails['username'] ?? '',
        lastMessage: map['lastMessage'] ?? '',
        lastMessageTime:
            (map['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
        avatarUrl: otherUserDetails['photoUrl'] ?? '',
        otherUserId: otherUserId,
        unreadCount: unread,
        isGroup: false,
        isPinned: mySettings['isPinned'] ?? false,
        isMuted: mySettings['isMuted'] ?? false,
      );
    }
  }

  // Helper to format time
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(lastMessageTime);

    if (difference.inDays == 0) {
      // Today - show time
      final hour = lastMessageTime.hour.toString().padLeft(2, '0');
      final minute = lastMessageTime.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${lastMessageTime.day}/${lastMessageTime.month}/${lastMessageTime.year}';
    }
  }
}
