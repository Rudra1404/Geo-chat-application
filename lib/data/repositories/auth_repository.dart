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

  /// Send sign-in link to email (passwordless OTP)
  Future<void> sendSignInLink(String email) async {
    final actionCodeSettings = ActionCodeSettings(
      url: 'https://geochat.page.link/verify',
      handleCodeInApp: true,
      androidPackageName: 'com.geochat.geochat',
      androidMinimumVersion: '21',
      iOSBundleId: 'com.geochat.geochat',
    );

    await _auth.sendSignInLinkToEmail(
      email: email,
      actionCodeSettings: actionCodeSettings,
    );
  }

  /// Verify sign-in link and complete authentication
  Future<UserCredential> signInWithEmailLink(String email, String link) async {
    final credential = await _auth.signInWithEmailLink(
      email: email,
      emailLink: link,
    );

    // Create or update user document
    await _createOrUpdateUser(credential.user!);

    return credential;
  }

  /// Create or update user document in Firestore
  Future<void> _createOrUpdateUser(User user) async {
    final userDoc = _firestore
        .collection(FirebaseCollections.users)
        .doc(user.uid);

    final docSnapshot = await userDoc.get();

    if (docSnapshot.exists) {
      // Update last login
      await userDoc.update({
        FirebaseFields.lastLogin: FieldValue.serverTimestamp(),
      });
    } else {
      // Create new user document
      final userModel = UserModel(
        id: user.uid,
        email: user.email ?? '',
        lastLogin: DateTime.now(),
      );
      await userDoc.set(userModel.toFirestore());
    }
  }

  /// Get user data from Firestore
  Future<UserModel?> getUserData(String odavod) async {
    final doc = await _firestore
        .collection(FirebaseCollections.users)
        .doc(odavod)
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

  /// Check if email link is valid
  bool isSignInWithEmailLink(String link) {
    return _auth.isSignInWithEmailLink(link);
  }

  /// Update FCM token for push notifications
  Future<void> updateFcmToken(String token) async {
    final user = currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirebaseCollections.users)
        .doc(user.uid)
        .update({FirebaseFields.fcmToken: token});
  }
}
