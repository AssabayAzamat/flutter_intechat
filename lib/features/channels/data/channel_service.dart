import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/media/attachment.dart';
import '../../../core/users/user_cache.dart';
import '../models/channel_model.dart';

class ChannelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _channelsCollection = 'channels';

  // Seed default channels (call once on app first launch or manually)
  Future<void> seedDefaultChannels() async {
    final defaultChannels = [
      // Development Category
      {
        'name': 'python-dev',
        'displayName': '#python-dev',
        'description': 'AI, scripting, and backend talk.',
        'category': 'Development',
        'iconEmoji': '🐍',
        'colorValue': const Color(0xFF9C27B0).toARGB32(), // Purple
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'name': 'web-tech',
        'displayName': '#web-tech',
        'description': 'JS, TS, and CSS/HTML frameworks.',
        'category': 'Development',
        'iconEmoji': '🌐',
        'colorValue': const Color(0xFF2196F3).toARGB32(), // Blue
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'name': 'mobile-dev',
        'displayName': '#mobile-dev',
        'description': 'iOS (Swift) and Android (Kotlin) talk.',
        'category': 'Development',
        'iconEmoji': '📱',
        'colorValue': const Color(0xFFFF9800).toARGB32(), // Orange
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
      // Infrastructure Category
      {
        'name': 'devops-cloud',
        'displayName': '#devops-cloud',
        'description': 'Docker, K8s, and AWS/Azure.',
        'category': 'Infrastructure',
        'iconEmoji': '☁️',
        'colorValue': const Color(0xFF00BCD4).toARGB32(), // Cyan
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
      // Community Category
      {
        'name': 'code-review',
        'displayName': '#code-review',
        'description': 'Users helping users debug.',
        'category': 'Community',
        'iconEmoji': '🔍',
        'colorValue': const Color(0xFF4CAF50).toARGB32(), // Green
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'name': 'tech-news',
        'displayName': '#tech-news',
        'description': 'Latest updates in the industry.',
        'category': 'Community',
        'iconEmoji': '📰',
        'colorValue': const Color(0xFFF44336).toARGB32(), // Red
        'memberIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      },
    ];

    // Check if channels already exist
    final snapshot = await _firestore.collection(_channelsCollection).get();
    if (snapshot.docs.isNotEmpty) {
      return;
    }

    // Seed channels
    for (final channelData in defaultChannels) {
      await _firestore.collection(_channelsCollection).add(channelData);
    }
  }

  // Get all available channels
  Stream<List<Channel>> getAllChannels() {
    return _firestore
        .collection(_channelsCollection)
        .orderBy('category')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Channel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  // Get channels user has joined
  Stream<List<Channel>> getUserChannels(String userId) {
    return _firestore
        .collection(_channelsCollection)
        .where('memberIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Channel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  // Join a channel
  Future<void> joinChannel(String channelId, String userId) async {
    await _firestore.collection(_channelsCollection).doc(channelId).update({
      'memberIds': FieldValue.arrayUnion([userId]),
    });
  }

  // Leave a channel
  Future<void> leaveChannel(String channelId, String userId) async {
    await _firestore.collection(_channelsCollection).doc(channelId).update({
      'memberIds': FieldValue.arrayRemove([userId]),
    });
  }

  // Check if user is a member of a channel
  Future<bool> isUserMember(String channelId, String userId) async {
    final doc = await _firestore
        .collection(_channelsCollection)
        .doc(channelId)
        .get();
    if (!doc.exists) return false;

    final channel = Channel.fromMap(doc.data()!, doc.id);
    return channel.isMember(userId);
  }

  // Get single channel by ID
  Future<Channel?> getChannel(String channelId) async {
    final doc = await _firestore
        .collection(_channelsCollection)
        .doc(channelId)
        .get();
    if (!doc.exists) return null;

    return Channel.fromMap(doc.data()!, doc.id);
  }

  /// Posts a message and updates the channel preview in one batch.
  Future<void> sendMessage({
    required String channelId,
    String text = '',
    Attachment? attachment,
  }) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    final user = await UserCache.instance.get(userId);
    final channel = _firestore.collection(_channelsCollection).doc(channelId);

    final batch = _firestore.batch();
    batch.set(channel.collection('messages').doc(), {
      'senderId': userId,
      'senderName': user?['name'] ?? user?['username'] ?? 'Unknown',
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'text',
      ...?attachment?.toMap(),
    });
    batch.update(channel, {
      'lastMessageText': messagePreview(text, attachment?.type),
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': userId,
    });
    await batch.commit();
  }

  CollectionReference<Map<String, dynamic>> messages(String channelId) =>
      _firestore
          .collection(_channelsCollection)
          .doc(channelId)
          .collection('messages');

  CollectionReference<Map<String, dynamic>> _reads(String userId) =>
      _firestore.collection('users').doc(userId).collection('channelReads');

  /// When the user last had each channel open.
  Stream<Map<String, DateTime>> readTimes(String userId) {
    return _reads(userId).snapshots().map(
      (snapshot) => {
        for (final doc in snapshot.docs)
          doc.id:
              (doc.data()['lastReadAt'] as Timestamp?)?.toDate() ??
              DateTime.now(),
      },
    );
  }

  Future<void> markRead(String channelId) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    await _reads(
      userId,
    ).doc(channelId).set({'lastReadAt': FieldValue.serverTimestamp()});
  }

  // Create a new channel
  Future<void> createChannel({
    required String name,
    required String description,
    required String category,
  }) async {
    // Generate a random color
    final colors = [
      const Color(0xFFE91E63), // Pink
      const Color(0xFF9C27B0), // Purple
      const Color(0xFF673AB7), // Deep Purple
      const Color(0xFF3F51B5), // Indigo
      const Color(0xFF2196F3), // Blue
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFF009688), // Teal
      const Color(0xFF4CAF50), // Green
      const Color(0xFFFFC107), // Amber
      const Color(0xFFFF5722), // Deep Orange
    ];
    final randomColor = (colors..shuffle()).first;

    final channelData = {
      'name': name.toLowerCase().replaceAll(' ', '-'),
      'displayName': name.startsWith('#') ? name : '#$name',
      'description': description,
      'category': category,
      'iconEmoji': '📢', // Default icon, can be customized later
      'colorValue': randomColor.toARGB32(),
      'memberIds': [],
      'createdAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection(_channelsCollection).add(channelData);
  }
}
