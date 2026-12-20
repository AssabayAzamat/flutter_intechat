import 'package:cloud_firestore/cloud_firestore.dart';

enum CallStatus { ringing, accepted, declined, ended }

/// How long an unanswered call keeps ringing.
const ringTime = Duration(seconds: 45);

class Call {
  final String id;
  final String callerId;
  final String calleeId;
  final bool video;
  final CallStatus status;
  final DateTime createdAt;

  const Call({
    required this.id,
    required this.callerId,
    required this.calleeId,
    required this.video,
    required this.status,
    required this.createdAt,
  });

  factory Call.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Call(
      id: doc.id,
      callerId: data['callerId'] as String? ?? '',
      calleeId: data['calleeId'] as String? ?? '',
      video: data['video'] == true,
      status: CallStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => CallStatus.ended,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Still ringing, and not for longer than [ringTime].
  bool isRinging(DateTime now) =>
      status == CallStatus.ringing && now.difference(createdAt) < ringTime;
}

/// One-to-one calls: the invitation lives in Firestore, the media in LiveKit.
class CallService {
  final FirebaseFirestore _db;

  CallService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _calls =>
      _db.collection('calls');

  /// Rings [calleeId]; returns the call id, which is also the room name.
  Future<String> start({
    required String callerId,
    required String calleeId,
    required bool video,
  }) async {
    final ref = await _calls.add({
      'callerId': callerId,
      'calleeId': calleeId,
      'video': video,
      'status': CallStatus.ringing.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Calls that are ringing for [me].
  Stream<List<Call>> incoming(String me) => _calls
      .where('calleeId', isEqualTo: me)
      .where('status', isEqualTo: CallStatus.ringing.name)
      .snapshots()
      .map((s) => [for (final d in s.docs) Call.fromDoc(d)]);

  Stream<Call> watch(String id) => _calls.doc(id).snapshots().map(Call.fromDoc);

  Future<void> _set(String id, CallStatus status) =>
      _calls.doc(id).update({'status': status.name});

  Future<void> accept(String id) => _set(id, CallStatus.accepted);
  Future<void> decline(String id) => _set(id, CallStatus.declined);
  Future<void> end(String id) => _set(id, CallStatus.ended);
}
