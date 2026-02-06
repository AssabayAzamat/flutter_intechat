import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/user_model.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Check if username is available
  Future<bool> checkUsernameAvailable(String username) async {
    final query = await _firestore
        .collection('users')
        .where('username', isEqualTo: username)
        .limit(1)
        .get();
    return query.docs.isEmpty;
  }

  // Sign Up
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String username,
    required String bio,
  }) async {
    try {
      // Check username availability
      final isAvailable = await checkUsernameAvailable(username);
      if (!isAvailable) {
        throw Exception('Username already taken');
      }

      // Create user in Auth
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // Create user doc in Firestore with timestamps
      if (userCredential.user != null) {
        final now = DateTime.now();
        final user = UserModel(
          id: userCredential.user!.uid,
          email: email,
          name: name,
          username: username,
          bio: bio,
          photoUrl: '',
          techStack: 'IT Professional',
          createdAt: now,
          lastSeen: now,
        );

        await _firestore.collection('users').doc(user.id).set(user.toMap());
      }
    } catch (e) {
      rethrow;
    }
  }

  // Update Profile
  Future<void> updateProfile({
    required String name,
    required String bio,
    String? username,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final Map<String, dynamic> updates = {'name': name, 'bio': bio};

        if (username != null && username.isNotEmpty) {
          updates['username'] = username.trim().toLowerCase();
        }

        await _firestore.collection('users').doc(user.uid).update(updates);
        notifyListeners(); // Notify UI to refresh
      } catch (e) {
        rethrow;
      }
    }
  }

  // Sign In
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      rethrow;
    }
  }

  // Sign In with Google
  Future<void> signInWithGoogle() async {
    try {
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();
      await _auth.signInWithPopup(googleProvider);

      // Create user doc if it doesn't exist
      final user = _auth.currentUser;
      if (user != null) {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (!doc.exists) {
          final newUser = UserModel(
            id: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? 'User',
            username:
                user.email?.split('@')[0] ?? 'user${user.uid.substring(0, 6)}',
            bio: 'IT Hub member',
          );
          await _firestore
              .collection('users')
              .doc(user.uid)
              .set(newUser.toMap());
        }
      }
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Google Sign-in Error: $e');
      }
      rethrow;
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
  Future<String> uploadProfilePhoto(File imageFile) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    try {
      // Create unique filename
      final fileName =
          'profile_${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('profile_photos/$fileName');

      // Upload file
      await ref.putFile(imageFile);

      // Get download URL
      final downloadUrl = await ref.getDownloadURL();

      // Update user document
      await _firestore.collection('users').doc(user.uid).update({
        'photoUrl': downloadUrl,
      });

      notifyListeners();
      return downloadUrl;
    } catch (e) {
      rethrow;
    }
  }
}
