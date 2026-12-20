import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Writes what others see about the current user. Both calls are best effort:
/// a failure must never interrupt the user.
class PresenceService {
  DocumentReference<Map<String, dynamic>>? get _me {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  Future<void> beat() async {
    try {
      await _me?.update({'lastActiveAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Presence update failed: $e');
    }
  }

  /// Accounts created before name search need the lowercase copy.
  Future<void> backfillSearchName() async {
    try {
      final data = (await _me?.get())?.data();
      final name = data?['name'] as String?;
      if (name != null && data?['nameLower'] != name.toLowerCase()) {
        await _me?.update({'nameLower': name.toLowerCase()});
      }
    } catch (e) {
      debugPrint('Search name update failed: $e');
    }
  }
}
