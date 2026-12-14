import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void>? _googleInitialization;

  Stream<User?> get authState => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // Email registration
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (!['buyer', 'seller'].contains(role)) {
      throw ArgumentError('Invalid user role');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;

    await user.updateDisplayName(name.trim());

    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name.trim(),
      'email': email.trim(),
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Email login
  Future<void> login({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Google Sign-In
  Future<UserCredential> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn.instance;

    await (_googleInitialization ??= googleSignIn.initialize());

    final googleUser = await googleSignIn.authenticate();

    final googleAuth = googleUser.authentication;

    if (googleAuth.idToken == null) {
      throw StateError('Google authentication token is missing.');
    }

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    return await _auth.signInWithCredential(credential);
  }

  // Complete profile for new users
  Future<void> completeGoogleProfile({required String role}) async {
    if (!['buyer', 'seller'].contains(role)) {
      throw ArgumentError('Invalid user role');
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    final profileRef = _db.collection('users').doc(user.uid);

    await _db.runTransaction((transaction) async {
      final profile = await transaction.get(profileRef);

      if (!profile.exists) {
        transaction.set(profileRef, {
          'uid': user.uid,
          'name': user.displayName ?? 'PropertyPulse User',
          'email': user.email ?? '',
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // Logout
  Future<void> logout() async {
    try {
      if (_googleInitialization != null) {
        await _googleInitialization;
        await GoogleSignIn.instance.signOut();
      }
    } finally {
      await _auth.signOut();
    }
  }

  // Retrieve user profile
  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile(String uid) {
    return _db.collection('users').doc(uid).get();
  }
}
