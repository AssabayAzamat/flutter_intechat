import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/conference_model.dart';

class ConferenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<List<CommunityConference>> getConferences() {
    return _firestore
        .collection('community_conferences')
        .orderBy('startTime', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return CommunityConference.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  /// One event as it changes; null once it is deleted.
  Stream<CommunityConference?> watch(String id) {
    return _firestore
        .collection('community_conferences')
        .doc(id)
        .snapshots()
        .map(
          (doc) => doc.exists
              ? CommunityConference.fromMap(doc.data()!, doc.id)
              : null,
        );
  }

  /// Get upcoming events that the user is interested in, sorted by date
  Stream<List<CommunityConference>> getUserInterestedUpcomingEvents(
    String userId, {
    int limit = 2,
  }) {
    if (userId.isEmpty) {
      return Stream.value([]);
    }

    return _firestore
        .collection('community_conferences')
        .where('interestedUserIds', arrayContains: userId)
        .where('startTime', isGreaterThan: Timestamp.now())
        .orderBy('startTime', descending: false)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return CommunityConference.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  /// Categories of every event the user marked, past ones included.
  Stream<List<String>> markedCategories(String userId) {
    return _firestore
        .collection('community_conferences')
        .where('interestedUserIds', arrayContains: userId)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              doc.data()['category'] as String? ?? '',
          ],
        );
  }

  Future<void> toggleInterest(String conferenceId) async {
    final userId = _auth.currentUser!.uid;
    final docRef = _firestore
        .collection('community_conferences')
        .doc(conferenceId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;

      final interested = List<String>.from(
        snapshot.data()!['interestedUserIds'] ?? [],
      );
      if (interested.contains(userId)) {
        interested.remove(userId);
      } else {
        interested.add(userId);
      }

      transaction.update(docRef, {'interestedUserIds': interested});
    });
  }

  Future<void> createConference(CommunityConference conference) async {
    if (conference.id.isNotEmpty) {
      await _firestore
          .collection('community_conferences')
          .doc(conference.id)
          .set(conference.toMap());
    } else {
      await _firestore
          .collection('community_conferences')
          .add(conference.toMap());
    }
  }

  Future<void> updateConference(CommunityConference conference) async {
    await _firestore.collection('community_conferences').doc(conference.id)
    // A moved event is reminded about again.
    .update({...conference.toMap(), 'reminderSent': false});
  }

  Future<void> deleteConference(String conferenceId) async {
    await _firestore
        .collection('community_conferences')
        .doc(conferenceId)
        .delete();
  }
}
