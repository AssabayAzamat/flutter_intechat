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

  /// Get upcoming events that the user is interested in, sorted by date
  /// Limited to 2 events for performance
  Stream<List<CommunityConference>> getUserInterestedUpcomingEvents(
    String userId,
  ) {
    if (userId.isEmpty) {
      return Stream.value([]);
    }

    return _firestore
        .collection('community_conferences')
        .where('interestedUserIds', arrayContains: userId)
        .where('startTime', isGreaterThan: Timestamp.now())
        .orderBy('startTime', descending: false)
        .limit(2)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return CommunityConference.fromMap(doc.data(), doc.id);
          }).toList();
        });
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
    await _firestore
        .collection('community_conferences')
        .doc(conference.id)
        .update(conference.toMap());
  }

  Future<void> deleteConference(String conferenceId) async {
    await _firestore
        .collection('community_conferences')
        .doc(conferenceId)
        .delete();
  }

  // Get all conferences (for cleanup)
  Future<List<CommunityConference>> getAllConferences() async {
    final snapshot = await _firestore.collection('community_conferences').get();
    return snapshot.docs.map((doc) {
      return CommunityConference.fromMap(doc.data(), doc.id);
    }).toList();
  }
}
