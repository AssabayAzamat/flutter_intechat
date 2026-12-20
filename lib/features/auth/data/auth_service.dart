import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../../core/media/attachment.dart';
import '../../../core/users/user_cache.dart';
import '../models/user_model.dart';
import '../username.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  late final Stream<User?> authChanges = _auth.authStateChanges().map((user) {
    // Every way of signing out ends up here.
    if (user == null) UserCache.instance.clear();
    return user;
  });

  bool _isProvisioning = false;
  bool get isProvisioning => _isProvisioning;

  void _setProvisioning(bool value) {
    _isProvisioning = value;
    notifyListeners();
  }

  // Check if username is available (requires a signed-in user)
  Future<bool> checkUsernameAvailable(String username) async {
    final name = normalizeUsername(username);
    final reservation = await _firestore
        .collection('usernames')
        .doc(name)
        .get();
    if (reservation.exists) {
      return reservation.data()!['uid'] == _auth.currentUser?.uid;
    }
    // Accounts created before `usernames` existed have no reservation.
    final query = await _firestore
        .collection('users')
        .where('username', isEqualTo: name)
        .limit(1)
        .get();
    return query.docs.every((doc) => doc.id == _auth.currentUser?.uid);
  }

  /// Writes the profile and reserves its username in one transaction.
  Future<void> _createProfile(UserModel user) async {
    if (!await checkUsernameAvailable(user.username)) {
      throw Exception('Username already taken');
    }
    final reservation = _firestore.collection('usernames').doc(user.username);
    await _firestore.runTransaction((transaction) async {
      if ((await transaction.get(reservation)).exists) {
        throw Exception('Username already taken');
      }
      transaction.set(reservation, {'uid': user.id});
      transaction.set(
        _firestore.collection('users').doc(user.id),
        user.toMap(),
      );
    });
  }

  // Sign Up
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String username,
    required String bio,
  }) async {
    final handle = normalizeUsername(username);
    final invalid = validateUsername(handle);
    if (invalid != null) throw Exception(invalid);

    _setProvisioning(true);
    try {
      // The account comes first: the database is closed to signed-out users.
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final created = credential.user!;
      try {
        final now = DateTime.now();
        await _createProfile(
          UserModel(
            id: created.uid,
            email: email,
            name: name,
            username: handle,
            bio: bio,
            techStack: 'IT Professional',
            createdAt: now,
            lastSeen: now,
          ),
        );
      } catch (_) {
        await created.delete();
        rethrow;
      }
    } finally {
      _setProvisioning(false);
    }
  }

  // Update Profile
  Future<void> updateProfile({
    required String name,
    required String bio,
    String? username,
    String? headline,
    List<String>? skills,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userDoc = _firestore.collection('users').doc(user.uid);
    final handle = normalizeUsername(username ?? '');

    await _firestore.runTransaction((transaction) async {
      final current = (await transaction.get(userDoc)).data()?['username'];
      final updates = <String, dynamic>{
        'name': name,
        'nameLower': name.toLowerCase(),
        'bio': bio,
        'headline': ?headline,
        'skills': ?skills,
      };

      if (handle.isNotEmpty && handle != current) {
        final usernames = _firestore.collection('usernames');
        final wanted = await transaction.get(usernames.doc(handle));
        if (wanted.exists && wanted.data()!['uid'] != user.uid) {
          throw Exception('Username already taken');
        }
        DocumentReference<Map<String, dynamic>>? previous;
        if (current is String && current.isNotEmpty && !current.contains('/')) {
          final doc = await transaction.get(usernames.doc(current));
          if (doc.data()?['uid'] == user.uid) previous = doc.reference;
        }
        transaction.set(usernames.doc(handle), {'uid': user.uid});
        if (previous != null) transaction.delete(previous);
        updates['username'] = handle;
      }

      transaction.update(userDoc, updates);
    });
    notifyListeners(); // Notify UI to refresh
  }

  // Sign In
  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Sign In with Google
  Future<void> signInWithGoogle() async {
    _setProvisioning(true);
    try {
      final googleProvider = GoogleAuthProvider();
      // Popups exist only in browsers; native platforms use the provider flow.
      final credential = kIsWeb
          ? await _auth.signInWithPopup(googleProvider)
          : await _auth.signInWithProvider(googleProvider);
      final user = credential.user!;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) return;

      final prefix = user.email?.split('@').first ?? 'user';
      var username = usernameFrom(prefix);
      if (!await checkUsernameAvailable(username)) {
        username = usernameFrom(
          prefix,
          suffix: '_${user.uid.substring(0, 6).toLowerCase()}',
        );
      }
      await _createProfile(
        UserModel(
          id: user.uid,
          email: user.email ?? '',
          name: user.displayName ?? 'User',
          username: username,
          bio: 'InteChat member',
        ),
      );
    } catch (e) {
      // Do not leave a session without a profile behind.
      await _auth.signOut();
      if (kDebugMode) debugPrint('Google Sign-in Error: $e');
      rethrow;
    } finally {
      _setProvisioning(false);
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Get User Details (Current User)
  Future<UserModel?> getUserDetails() async {
    final user = _auth.currentUser;
    if (user != null) {
      return getUserById(user.uid);
    }
    return null;
  }

  // Get User Details by ID
  Future<UserModel?> getUserById(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  // Update Password
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('No user logged in');
    }

    try {
      // Re-authenticate user first
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      rethrow;
    }
  }

  // Upload Profile Photo
  Future<String> uploadProfilePhoto(PickedAttachment image) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    // The name pattern is fixed by storage.rules.
    final fileName =
        'profile_${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref().child('profile_photos/$fileName');
    await ref.putData(
      image.bytes,
      SettableMetadata(contentType: image.contentType),
    );
    final downloadUrl = await ref.getDownloadURL();

    await _firestore.collection('users').doc(user.uid).update({
      'photoUrl': downloadUrl,
    });

    notifyListeners();
    return downloadUrl;
  }
}
