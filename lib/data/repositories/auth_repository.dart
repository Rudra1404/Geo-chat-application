import 'dart:math';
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

  // ─── SIGN IN ────────────────────────────────────────────────────────────────

  /// Sign in with email and password using real Firebase Auth.
  /// Throws descriptive exceptions for wrong password / user not found.
  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _updateLastLogin(credential.user!);
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'invalid-credential':
          // Check if the email exists in our users collection
          final emailExists = await _emailExistsInFirestore(email.trim());
          if (emailExists) {
            throw Exception('Password is incorrect. Please try again.');
          } else {
            throw Exception(
                'No account found with this email. Please register first.');
          }
        case 'wrong-password':
          throw Exception('Password is incorrect. Please try again.');
        case 'invalid-email':
          throw Exception('Please enter a valid email address.');
        case 'user-disabled':
          throw Exception('This account has been disabled.');
        case 'too-many-requests':
          throw Exception('Too many attempts. Please try again later.');
        default:
          // For newer Firebase SDK, wrong-password may come as invalid-credential
          // Do the same check
          final emailExists = await _emailExistsInFirestore(email.trim());
          if (emailExists) {
            throw Exception('Password is incorrect. Please try again.');
          } else {
            throw Exception(
                'No account found with this email. Please register first.');
          }
      }
    }
  }

  // ─── OTP / REGISTRATION FLOW ────────────────────────────────────────────────

  /// Check whether an email is valid format (client-side regex).
  bool isValidEmail(String email) {
    return RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(email.trim());
  }

  /// Step 1: Generate OTP, store in Firestore, and trigger a real email
  /// via the "Trigger Email from Firestore" Firebase Extension.
  /// The extension watches the `mail` collection and sends emails via SMTP.
  Future<void> sendOtpForRegistration(String email) async {
    final trimmedEmail = email.trim();

    // Check if already registered
    final alreadyExists = await _emailExistsInFirestore(trimmedEmail);
    if (alreadyExists) {
      throw Exception(
          'An account with this email already exists. Please sign in instead.');
    }

    // Generate a 6-digit OTP and store with 10-minute expiry
    final otp = _generateOtp();
    final expiry = DateTime.now().add(const Duration(minutes: 10));

    await _firestore
        .collection('pending_registrations')
        .doc(trimmedEmail)
        .set({
      'otp': otp,
      'expiresAt': Timestamp.fromDate(expiry),
      'createdAt': FieldValue.serverTimestamp(),
      'email': trimmedEmail,
      'verified': false,
    });

    // Write to the `mail` collection — the "Trigger Email from Firestore"
    // Firebase Extension picks this up and sends the email via your SMTP config.
    await _firestore.collection('mail').add({
      'to': trimmedEmail,
      'message': {
        'subject': 'Your GeoChat Verification Code',
        'html': '''
          <div style="font-family: Arial, sans-serif; max-width: 480px; margin: auto;">
            <h2 style="color: #6366F1;">🌍 GeoChat — Email Verification</h2>
            <p>Hello! Your one-time verification code is:</p>
            <div style="
              font-size: 36px;
              font-weight: bold;
              letter-spacing: 10px;
              color: #6366F1;
              background: #f0f0ff;
              border-radius: 8px;
              padding: 16px 24px;
              text-align: center;
              margin: 20px 0;
            ">$otp</div>
            <p style="color: #555;">This code expires in <strong>10 minutes</strong>.</p>
            <p style="color: #555;">If you did not request this, please ignore this email.</p>
            <hr style="margin-top: 32px; border: none; border-top: 1px solid #eee;">
            <p style="font-size: 12px; color: #aaa;">GeoChat — Connect with people nearby</p>
          </div>
        ''',
      },
    });
  }

  /// Step 2: Verify the OTP the user entered.
  Future<void> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final trimmedEmail = email.trim();
    final doc = await _firestore
        .collection('pending_registrations')
        .doc(trimmedEmail)
        .get();

    if (!doc.exists) {
      throw Exception('OTP expired or not found. Please request a new one.');
    }

    final data = doc.data()!;
    final storedOtp = data['otp'] as String;
    final expiresAt = (data['expiresAt'] as Timestamp).toDate();

    if (DateTime.now().isAfter(expiresAt)) {
      await doc.reference.delete();
      throw Exception('OTP has expired. Please request a new one.');
    }

    if (otp.trim() != storedOtp) {
      throw Exception('Wrong OTP. Please try again.');
    }

    // OTP is correct — mark as verified (don't delete yet, need for registration)
    await doc.reference.update({'verified': true});
  }

  /// Step 3: Complete registration — create Firebase Auth user + Firestore profile.
  Future<User> completeRegistration({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();

    // Confirm OTP was verified
    final doc = await _firestore
        .collection('pending_registrations')
        .doc(trimmedEmail)
        .get();

    if (!doc.exists || doc.data()?['verified'] != true) {
      throw Exception('Email not verified. Please complete OTP verification.');
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user!;

      // Create Firestore user profile
      final userModel = UserModel(
        id: user.uid,
        email: trimmedEmail,
        lastLogin: DateTime.now(),
      );
      await _firestore
          .collection(FirebaseCollections.users)
          .doc(user.uid)
          .set(userModel.toFirestore());

      // Clean up pending registration
      await doc.reference.delete();

      return user;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception(
              'An account with this email already exists. Please sign in.');
        case 'weak-password':
          throw Exception('Password is too weak. Please choose a stronger one.');
        default:
          throw Exception('Registration failed: ${e.message}');
      }
    }
  }

  // ─── HELPERS ────────────────────────────────────────────────────────────────

  String _generateOtp() {
    final rand = Random.secure();
    return List.generate(6, (_) => rand.nextInt(10)).join();
  }

  Future<bool> _emailExistsInFirestore(String email) async {
    final query = await _firestore
        .collection(FirebaseCollections.users)
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    return query.docs.isNotEmpty;
  }

  Future<void> _updateLastLogin(User user) async {
    try {
      await _firestore
          .collection(FirebaseCollections.users)
          .doc(user.uid)
          .update({FirebaseFields.lastLogin: FieldValue.serverTimestamp()});
    } catch (_) {}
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

    await _firestore
        .collection(FirebaseCollections.users)
        .doc(user.uid)
        .update({FirebaseFields.fcmToken: token});
  }

  /// Get the OTP for a pending registration (for dev/debug display only)
  Future<String?> getOtpForDebug(String email) async {
    try {
      final doc = await _firestore
          .collection('pending_registrations')
          .doc(email.trim())
          .get();
      return doc.data()?['otp'] as String?;
    } catch (_) {
      return null;
    }
  }
}
