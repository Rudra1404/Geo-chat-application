import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';
import '../../core/constants/firebase_constants.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Current authenticated user
  User? get currentUser => _auth.currentUser;

  /// Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign in with email (uses anonymous auth + stores email in profile)
  /// This works without any Firebase Console setup
  Future<User> signIn({required String email, required String password}) async {
    print('[AUTH] Signing in with email: $email');

    // Sign in anonymously (always works, no setup needed)
    UserCredential credential;

    if (_auth.currentUser != null) {
      // Already signed in, reuse
      print('[AUTH] Reusing existing user: ${_auth.currentUser!.uid}');
      credential = await _auth.signInAnonymously();
    } else {
      credential = await _auth.signInAnonymously();
    }

    final user = credential.user!;
    print('[AUTH] Signed in as: ${user.uid}');

    // Store email in Firestore user profile
    await _createOrUpdateUser(user, email);

    return user;
  }

  /// Create or update user document in Firestore
  Future<void> _createOrUpdateUser(User user, String email) async {
    try {
      final userDoc = _firestore
          .collection(FirebaseCollections.users)
          .doc(user.uid);

      final docSnapshot = await userDoc.get();

      if (docSnapshot.exists) {
        await userDoc.update({
          'email': email,
          FirebaseFields.lastLogin: FieldValue.serverTimestamp(),
        });
      } else {
        final userModel = UserModel(
          id: user.uid,
          email: email,
          lastLogin: DateTime.now(),
        );
        await userDoc.set(userModel.toFirestore());
      }
      print('[AUTH] User document saved for: ${user.uid}');
    } catch (e) {
      print('[AUTH] Warning: Could not save user doc: $e');
      // Don't throw - auth was successful
    }
  }

  /// Get user data from Firestore
  Future<UserModel?> getUserData(String userId) async {
    final doc = await _firestore
        .collection(FirebaseCollections.users)
        .doc(userId)
        .get();

    if (doc.exists) {
      return UserModel.fromFirestore(doc);
    }
    return null;
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Update FCM token for push notifications
  Future<void> updateFcmToken(String token) async {
    final user = currentUser;
    if (user == null) return;

    await _firestore.collection(FirebaseCollections.users).doc(user.uid).update(
      {FirebaseFields.fcmToken: token},
    );
  }
}
