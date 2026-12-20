import 'package:cloud_firestore/cloud_firestore.dart';
import '../receipts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/media/attachment.dart';
import '../../../core/media/upload_service.dart';
import '../../../core/users/user_cache.dart';
import '../models/chat_model.dart';

typedef ChatState = ({List<String>? participants, int unread});

/// Admins after [leaving] is gone. A group is never left without one: the
/// longest-standing member takes over.
List<String> succeedAdmins(
  List<String> admins,
  List<String> remaining,
  String leaving,
) {
  final left = admins.where((id) => id != leaving).toList();
  if (left.isEmpty && remaining.isNotEmpty) left.add(remaining.first);
  return left;
}

class MessageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get or create a chat between two users
  Future<String> getOrCreateChat({
    required String otherUserId,
    required String otherUserName,
    required String otherUserPhotoUrl,
    required String otherUsername,
  }) async {
    final currentUserId = _auth.currentUser!.uid;

    // Create a consistent chat ID (alphabetically sorted user IDs)
    final List<String> userIds = [currentUserId, otherUserId]..sort();
    final chatId = '${userIds[0]}_${userIds[1]}';

    final chatDoc = _firestore.collection('chats').doc(chatId);
    final chatSnapshot = await chatDoc.get();

    if (!chatSnapshot.exists) {
      // Get current user details
      final currentUserDoc = await _firestore
          .collection('users')
          .doc(currentUserId)
          .get();
      final currentUserData = currentUserDoc.data()!;

      // Create new chat
      await chatDoc.set({
        'participants': [currentUserId, otherUserId],
        'participantDetails': {
          currentUserId: {
            'name': currentUserData['name'],
            'photoUrl': currentUserData['photoUrl'] ?? '',
            'username': currentUserData['username'],
          },
          otherUserId: {
            'name': otherUserName,
            'photoUrl': otherUserPhotoUrl,
            'username': otherUsername,
          },
        },
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  /// Sends text, an uploaded attachment, or both, and bumps the unread
  /// counter of everyone else in the chat.
  Future<void> sendMessage({
    required String chatId,
    String text = '',
    Attachment? attachment,
    List<String>? participants,
  }) async {
    final currentUserId = _auth.currentUser!.uid;
    final chatRef = _firestore.collection('chats').doc(chatId);

    final userData = await UserCache.instance.get(currentUserId) ?? {};
    // An open chat already knows its members; otherwise read them.
    final members =
        participants ??
        List<String>.from((await chatRef.get()).data()?['participants'] ?? []);

    final batch = _firestore.batch();
    batch.set(chatRef.collection('messages').doc(), {
      'text': text,
      'senderId': currentUserId,
      'senderName': userData['name'] ?? 'Unknown',
      'senderPhoto': userData['photoUrl'] ?? '',
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      ...?attachment?.toMap(),
    });
    batch.update(chatRef, {
      'lastMessage': messagePreview(text, attachment?.type),
      'lastMessageTime': FieldValue.serverTimestamp(),
      for (final id in members)
        if (id != currentUserId) 'unread.$id': FieldValue.increment(1),
    });
    await batch.commit();
  }

  /// Members of one chat and how many messages wait for the current user.
  Stream<ChatState> chatStream(String chatId) {
    final currentUserId = _auth.currentUser!.uid;
    return _firestore.collection('chats').doc(chatId).snapshots().map((doc) {
      final data = doc.data();
      return (
        participants: data == null
            ? null
            : List<String>.from(data['participants'] ?? []),
        unread: (data?['unread']?[currentUserId] as num? ?? 0).toInt(),
      );
    });
  }

  Future<void> markRead(String chatId) async {
    await _firestore.collection('chats').doc(chatId).update({
      'unread.${_auth.currentUser!.uid}': 0,
      'readAt.${_auth.currentUser!.uid}': FieldValue.serverTimestamp(),
    });
  }

  /// Tells the other members that the current user is typing now.
  Future<void> setTyping(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'typing.${_auth.currentUser!.uid}': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // A missed "typing" is not worth an error.
    }
  }

  /// When each member last read the chat, and who is typing.
  Stream<({Map<String, DateTime> readAt, Map<String, DateTime> typing})>
  receiptStream(String chatId) =>
      _firestore.collection('chats').doc(chatId).snapshots().map((doc) {
        final data = doc.data();
        return (
          readAt: timesOf(data?['readAt']),
          typing: timesOf(data?['typing']),
        );
      });

  CollectionReference<Map<String, dynamic>> messages(String chatId) =>
      _firestore.collection('chats').doc(chatId).collection('messages');

  Stream<DocumentSnapshot<Map<String, dynamic>>> chatDocStream(String chatId) =>
      _firestore.collection('chats').doc(chatId).snapshots();

  // Get user's chats stream
  Stream<List<ChatPreview>> getUserChatsStream() {
    final currentUserId = _auth.currentUser!.uid;

    return _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        // Removed orderBy to avoid composite index requirement
        .snapshots()
        .map((snapshot) {
          final chats = snapshot.docs.map((doc) {
            final data = doc.data();
            return ChatPreview.fromMap(data, doc.id, currentUserId);
          }).toList();

          // Sort by pinned status (descending) then lastMessageTime (descending)
          chats.sort((a, b) {
            if (a.isPinned != b.isPinned) {
              return a.isPinned ? -1 : 1;
            }
            return b.lastMessageTime.compareTo(a.lastMessageTime);
          });

          return chats;
        });
  }

  // Create a new group chat
  Future<String> createGroupChat({
    required String groupName,
    required List<String> participantIds,
    String? groupIcon,
    String? description,
  }) async {
    final currentUserId = _auth.currentUser!.uid;

    // Create a new chat document (auto-generated ID)
    final chatRef = _firestore.collection('chats').doc();

    // Build participants map
    Map<String, dynamic> participantsMap = {};

    // Add all selected participants
    final docs = await Future.wait([
      for (final id in participantIds)
        _firestore.collection('users').doc(id).get(),
    ]);
    for (final userDoc in docs) {
      if (!userDoc.exists) continue;
      final userData = userDoc.data()!;
      participantsMap[userDoc.id] = {
        'name': userData['name'] ?? 'Unknown',
        'photoUrl': userData['photoUrl'] ?? '',
        'username': userData['username'] ?? '',
      };
    }

    // Add current user
    final currentUserDoc = await _firestore
        .collection('users')
        .doc(currentUserId)
        .get();
    final currentUserData = currentUserDoc.data()!;

    participantsMap[currentUserId] = {
      'name': currentUserData['name'],
      'photoUrl': currentUserData['photoUrl'] ?? '',
      'username': currentUserData['username'],
    };

    // All participant IDs including current user
    final allParticipants = [currentUserId, ...participantIds];

    // Create the group chat document
    await chatRef.set({
      'participants': allParticipants,
      'participantsMap': participantsMap,
      'isGroup': true,
      'groupName': groupName,
      'groupIcon': groupIcon ?? '',
      'groupDescription': description ?? '',
      'admins': [currentUserId], // Creator is admin
      'createdBy': currentUserId,
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': 'Group created',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'settings': {
        'onlyAdminsCanSend': false,
        'membersCanAddOthers': true,
        'membersCanEditInfo': false,
      },
    });

    return chatRef.id;
  }

  // Update group info
  Future<void> updateGroupInfo({
    required String chatId,
    String? name,
    String? photoUrl,
    String? description,
  }) async {
    final Map<String, dynamic> updates = {};
    if (name != null) updates['groupName'] = name;
    if (photoUrl != null) updates['groupIcon'] = photoUrl;
    if (description != null) updates['groupDescription'] = description;

    if (updates.isNotEmpty) {
      await _firestore.collection('chats').doc(chatId).update(updates);
    }
  }

  /// Uploads a new group photo and returns its URL.
  Future<String> setGroupIcon(String chatId, PickedAttachment image) async {
    final icon = await UploadService.upload('group_icons/$chatId', image);
    await updateGroupInfo(chatId: chatId, photoUrl: icon.url);
    return icon.url;
  }

  // Remove participant from group.
  // A batch rather than a transaction: it updates the local cache at once, so
  // the chat leaves the list even when access to it is already gone.
  Future<void> removeParticipant({
    required String chatId,
    required String userId,
  }) async {
    final chatDoc = _firestore.collection('chats').doc(chatId);
    final data = (await chatDoc.get()).data();
    if (data == null || data['isGroup'] != true) return;

    final participants = List<String>.from(data['participants'])
      ..remove(userId);
    final admins = List<String>.from(data['admins'] ?? []);

    final batch = _firestore.batch();
    batch.update(chatDoc, {
      'participants': FieldValue.arrayRemove([userId]),
      'participantsMap.$userId': FieldValue.delete(),
      'admins': succeedAdmins(admins, participants, userId),
    });
    batch.set(chatDoc.collection('messages').doc(), {
      'text': 'A participant left the group',
      'senderId': 'system',
      'senderName': 'System',
      'senderPhoto': '',
      'timestamp': FieldValue.serverTimestamp(),
      'read': true,
      'isSystem': true,
    });
    await batch.commit();
  }

  // Leave group
  Future<void> leaveGroup({required String chatId}) async {
    final currentUserId = _auth.currentUser!.uid;
    await removeParticipant(chatId: chatId, userId: currentUserId);
  }

  // Add participant to group
  Future<void> addParticipant({
    required String chatId,
    required String userId,
  }) async {
    final chatDoc = _firestore.collection('chats').doc(chatId);

    // Get user details
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) throw Exception('User not found');
    final userData = userDoc.data()!;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(chatDoc);
      if (!snapshot.exists) return;

      final data = snapshot.data()!;
      final participants = List<String>.from(data['participants']);
      final participantsMap = Map<String, dynamic>.from(
        data['participantsMap'],
      );

      if (!participants.contains(userId)) {
        participants.add(userId);
        participantsMap[userId] = {
          'name': userData['name'] ?? 'Unknown',
          'photoUrl': userData['photoUrl'] ?? '',
          'username': userData['username'] ?? '',
        };

        transaction.update(chatDoc, {
          'participants': participants,
          'participantsMap': participantsMap,
        });

        // Add system message
        final messagesCol = chatDoc.collection('messages');
        final newMessageRef = messagesCol.doc();
        transaction.set(newMessageRef, {
          'text': '${userData['name'] ?? 'A user'} was added to the group',
          'senderId': 'system',
          'senderName': 'System',
          'senderPhoto': '',
          'timestamp': FieldValue.serverTimestamp(),
          'read': true,
          'isSystem': true,
        });
      }
    });
  }

  // Toggle admin status
  Future<void> toggleAdmin({
    required String chatId,
    required String userId,
    required bool makeAdmin,
  }) async {
    final chatDoc = _firestore.collection('chats').doc(chatId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(chatDoc);
      if (!snapshot.exists) return;

      final data = snapshot.data()!;
      final admins = List<String>.from(data['admins'] ?? []);

      if (makeAdmin) {
        if (!admins.contains(userId)) admins.add(userId);
      } else {
        admins.remove(userId);
      }

      transaction.update(chatDoc, {'admins': admins});
    });
  }

  // Toggle pin status
  Future<void> togglePin({
    required String chatId,
    required bool isPinned,
  }) async {
    final currentUserId = _auth.currentUser!.uid;
    await _firestore.collection('chats').doc(chatId).set({
      'userSettings': {
        currentUserId: {'isPinned': isPinned},
      },
    }, SetOptions(merge: true));
  }

  // Toggle mute status
  Future<void> toggleMute({
    required String chatId,
    required bool isMuted,
  }) async {
    final currentUserId = _auth.currentUser!.uid;
    await _firestore.collection('chats').doc(chatId).set({
      'userSettings': {
        currentUserId: {'isMuted': isMuted},
      },
    }, SetOptions(merge: true));
  }

  // Delete chat (remove self from participants)
  Future<void> deleteChat(String chatId) async {
    final currentUserId = _auth.currentUser!.uid;
    final chatDoc = _firestore.collection('chats').doc(chatId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(chatDoc);
      if (!snapshot.exists) return;

      final data = snapshot.data()!;
      final participants = List<String>.from(data['participants'] ?? []);
      final participantsMap = Map<String, dynamic>.from(
        data['participantsMap'] ?? {},
      );

      // Remove self
      participants.remove(currentUserId);
      participantsMap.remove(currentUserId);

      // If no participants left, delete the chat document?
      // Optional: Clean up empty chats. For now, just leave them.
      // But if it's a 1-on-1, and both delete, we might want to keep history?
      // Let's just remove the user.

      transaction.update(chatDoc, {
        'participants': participants,
        'participantsMap': participantsMap,
      });
    });
  }
}
