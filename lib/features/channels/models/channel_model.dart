import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Channel {
  final String id;
  final String name; // "python-dev"
  final String displayName; // "#python-dev"
  final String description;
  final String category; // "Development", "Infrastructure", "Community"
  final String iconEmoji;
  final Color color;
  final List<String> memberIds;
  final DateTime createdAt;
  final String? lastMessageText;
  final DateTime? lastMessageTime;
  final String? lastMessageSenderId;
  final int unreadCount;

  Channel({
    required this.id,
    required this.name,
    required this.displayName,
    required this.description,
    required this.category,
    required this.iconEmoji,
    required this.color,
    required this.memberIds,
    required this.createdAt,
    this.lastMessageText,
    this.lastMessageTime,
    this.lastMessageSenderId,
    this.unreadCount = 0,
  });

  factory Channel.fromMap(Map<String, dynamic> map, String id) {
    return Channel(
      id: id,
      name: map['name'] ?? '',
      displayName: map['displayName'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      iconEmoji: map['iconEmoji'] ?? '💬',
      color: Color(map['colorValue'] ?? 0xFF2196F3),
      memberIds: List<String>.from(map['memberIds'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessageText: map['lastMessageText'],
      lastMessageTime: (map['lastMessageTime'] as Timestamp?)?.toDate(),
      lastMessageSenderId: map['lastMessageSenderId'],
      unreadCount: map['unreadCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'displayName': displayName,
      'description': description,
      'category': category,
      'iconEmoji': iconEmoji,
      'colorValue': color.toARGB32(),
      'memberIds': memberIds,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastMessageText': lastMessageText,
      'lastMessageTime': lastMessageTime != null
          ? Timestamp.fromDate(lastMessageTime!)
          : null,
      'lastMessageSenderId': lastMessageSenderId,
      'unreadCount': unreadCount,
    };
  }

  Channel copyWith({
    String? id,
    String? name,
    String? displayName,
    String? description,
    String? category,
    String? iconEmoji,
    Color? color,
    List<String>? memberIds,
    DateTime? createdAt,
    String? lastMessageText,
    DateTime? lastMessageTime,
    String? lastMessageSenderId,
    int? unreadCount,
  }) {
    return Channel(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      description: description ?? this.description,
      category: category ?? this.category,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      color: color ?? this.color,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt ?? this.createdAt,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }

  int get memberCount => memberIds.length;

  bool isMember(String userId) => memberIds.contains(userId);

  /// Someone else wrote after the user last had the channel open.
  bool hasUnread(String userId, DateTime? lastReadAt) {
    final last = lastMessageTime;
    if (last == null || lastMessageSenderId == userId) return false;
    return lastReadAt == null || last.isAfter(lastReadAt);
  }
}
