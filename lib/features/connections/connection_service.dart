import 'package:cloud_firestore/cloud_firestore.dart';

/// Who follows whom. One document per pair, `follows/{from}_{to}`.
class ConnectionService {
  final FirebaseFirestore _db;

  ConnectionService([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  static String idFor(String from, String to) => '${from}_$to';

  DocumentReference<Map<String, dynamic>> _doc(String from, String to) =>
      _db.collection('follows').doc(idFor(from, to));

  Stream<bool> isFollowing(String me, String other) =>
      _doc(me, other).snapshots().map((s) => s.exists);

  Future<void> follow(String me, String other) async {
    if (me == other) return;
    await _doc(
      me,
      other,
    ).set({'from': me, 'to': other, 'at': FieldValue.serverTimestamp()});
  }

  Future<void> unfollow(String me, String other) => _doc(me, other).delete();

  Future<int> followers(String userId) async =>
      (await _db
              .collection('follows')
              .where('to', isEqualTo: userId)
              .count()
              .get())
          .count ??
      0;

  Future<int> following(String userId) async =>
      (await _db
              .collection('follows')
              .where('from', isEqualTo: userId)
              .count()
              .get())
          .count ??
      0;
}
