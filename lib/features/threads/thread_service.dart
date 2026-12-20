import 'package:cloud_firestore/cloud_firestore.dart';

class Reply {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime time;

  const Reply({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.time,
  });

  factory Reply.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Reply(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '',
      text: data['text'] as String? ?? '',
      time: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Replies under a channel message, and "Solved" on the question.
class ThreadService {
  final FirebaseFirestore _db;

  ThreadService([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _message(
    String channelId,
    String messageId,
  ) => _db
      .collection('channels')
      .doc(channelId)
      .collection('messages')
      .doc(messageId);

  /// Oldest first.
  Stream<List<Reply>> replies(String channelId, String messageId) =>
      _message(channelId, messageId)
          .collection('replies')
          .orderBy('timestamp')
          .snapshots()
          .map((s) => [for (final d in s.docs) Reply.fromDoc(d)]);

  Future<void> reply({
    required String channelId,
    required String messageId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final body = text.trim();
    if (body.isEmpty) throw ArgumentError('A reply needs some text');
    final message = _message(channelId, messageId);
    final batch = _db.batch();
    batch.set(message.collection('replies').doc(), {
      'senderId': senderId,
      'senderName': senderName,
      'text': body,
      'timestamp': FieldValue.serverTimestamp(),
    });
    batch.update(message, {'replyCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> setSolved(
    String channelId,
    String messageId, {
    required bool solved,
  }) => _message(channelId, messageId).update({'solved': solved});
}

/// "Reply", "1 reply", "5 replies".
String replyLabel(int count) => count == 0
    ? 'Reply'
    : count == 1
    ? '1 reply'
    : '$count replies';
