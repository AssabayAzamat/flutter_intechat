import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/community_conference.dart';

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
}
