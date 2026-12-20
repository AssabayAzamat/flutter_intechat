import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Public key for browser push (Firebase console, Cloud Messaging, Web Push
/// certificates). Without it the web build cannot register for reminders.
const kVapidKey = String.fromEnvironment('VAPID_KEY');

/// Turns event reminders on and off for this device. A device that wants them
/// stores its push token under the user; the server reads the tokens.
class ReminderService {
  final FirebaseFirestore _db;
  final Future<bool> Function() _askPermission;
  final Future<String?> Function() _token;

  ReminderService({
    FirebaseFirestore? db,
    Future<bool> Function()? askPermission,
    Future<String?> Function()? token,
  }) : _db = db ?? FirebaseFirestore.instance,
       _askPermission = askPermission ?? _ask,
       _token = token ?? _deviceToken;

  static Future<bool> _ask() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  static Future<String?> _deviceToken() => FirebaseMessaging.instance.getToken(
    vapidKey: kIsWeb && kVapidKey.isNotEmpty ? kVapidKey : null,
  );

  /// Whether this build can register at all.
  static bool get supported =>
      !kIsWeb || kVapidKey.isNotEmpty; // The browser needs the key.

  DocumentReference<Map<String, dynamic>> _doc(String uid, String token) =>
      _db.collection('users').doc(uid).collection('fcmTokens').doc(token);

  Future<bool> isEnabled(String uid) async {
    final token = await _token();
    if (token == null) return false;
    return (await _doc(uid, token).get()).exists;
  }

  /// Asks permission and registers this device. False when it was refused.
  Future<bool> enable(String uid) async {
    if (!await _askPermission()) return false;
    final token = await _token();
    if (token == null) return false;
    await _doc(uid, token).set({
      'at': FieldValue.serverTimestamp(),
      'platform': defaultTargetPlatform.name,
    });
    return true;
  }

  Future<void> disable(String uid) async {
    final token = await _token();
    if (token != null) await _doc(uid, token).delete();
  }
}
