import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Lounge {
  final String id;
  final String title;
  final String topic;
  final String hostId;
  final DateTime createdAt;

  const Lounge({
    required this.id,
    required this.title,
    required this.topic,
    required this.hostId,
    required this.createdAt,
  });

  factory Lounge.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Lounge(
      id: doc.id,
      title: data['title'] as String? ?? '',
      topic: data['topic'] as String? ?? '',
      hostId: data['hostId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Voice lounges: rooms listed in Firestore, audio carried by LiveKit.
class LoungeService {
  final FirebaseFirestore _db;

  LoungeService([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _lounges =>
      _db.collection('lounges');

  Stream<List<Lounge>> lounges() => _lounges
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => [for (final d in s.docs) Lounge.fromDoc(d)]);

  Future<void> create({
    required String hostId,
    required String title,
    String topic = '',
  }) async {
    final name = title.trim();
    if (name.isEmpty) throw ArgumentError('A lounge needs a title');
    await _lounges.add({
      'title': name,
      'topic': topic.trim(),
      'hostId': hostId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> close(String id) => _lounges.doc(id).delete();
}

/// The `/api/livekit-token` serverless function.
class LiveKitApi {
  static const _site = 'https://intechat-web.vercel.app';
  static const _override = String.fromEnvironment('LIVEKIT_ENDPOINT');

  static Uri get _endpoint {
    if (_override.isNotEmpty) return Uri.parse(_override);
    return kIsWeb
        ? Uri.base.resolve('/api/livekit-token')
        : Uri.parse('$_site/api/livekit-token');
  }

  static Future<bool>? _configured;

  /// Whether the server has LiveKit keys; the lounges hide otherwise.
  static Future<bool> isConfigured() => _configured ??= _probe();

  static Future<bool> _probe() async {
    try {
      final response = await http
          .get(_endpoint)
          .timeout(const Duration(seconds: 5));
      return jsonDecode(response.body)['configured'] == true;
    } catch (_) {
      _configured = null; // Ask again next time.
      return false;
    }
  }

  /// A token and the server address to join [room].
  static Future<({String token, String url})> join(String room) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final response = await http
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({'room': room}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Could not join (${response.statusCode})');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return (token: body['token'] as String, url: body['url'] as String);
  }
}
