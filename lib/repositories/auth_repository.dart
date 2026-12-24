import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Talks to Firebase Authentication and creates the Firestore profile.
class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Emits the user whenever login state changes (also on app restart).
  Stream<User?> get authChanges => _auth.authStateChanges();

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> register(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    // Password is NOT stored in Firestore. Firebase Auth keeps it securely.
    await _db.collection('users').doc(cred.user!.uid).set({
      'email': email,
      'isVip': false,
      'paymentPending': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> logout() => _auth.signOut();
}
