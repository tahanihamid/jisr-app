import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // Firebase Auth needs an email, so the student ID is turned into an
  // internal email. No real email is sent to this address.
  String _emailFromId(String studentId) =>
      '${studentId.trim()}@students.jisr.app';

  Future<void> register({
    required String studentId,
    required String password,
    required String fullName,
    required String major,
    required int year,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: _emailFromId(studentId),
      password: password,
    );
    await cred.user!.updateDisplayName(fullName);

    // Create the student's profile document in Firestore
    await _db.collection('users').doc(cred.user!.uid).set({
      'fullName': fullName.trim(),
      'studentId': studentId.trim(),
      'major': major,
      'year': year,
      'canTeach': <String>[],
      'wantToLearn': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signIn({
    required String studentId,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: _emailFromId(studentId),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  // Turns Firebase error codes into messages a student can understand
  String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'This student ID is already registered. Try signing in.';
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Wrong student ID or password.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'network-request-failed':
          return 'No internet connection. Please try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment.';
      }
      return e.message ?? 'Something went wrong.';
    }
    return 'Something went wrong. Please try again.';
  }
}