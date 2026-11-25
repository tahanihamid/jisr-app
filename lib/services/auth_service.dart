import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

// A message that is already written for the student
class AppMessage implements Exception {
  final String message;
  const AppMessage(this.message);
}

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // Accounts created in the first version used an internal email made from
  // the student ID. We keep supporting them.
  String _legacyEmail(String id) => '$id@students.jisr.app';

  // Finds the email that belongs to a student ID
  Future<String?> _emailForId(String id) async {
    try {
      final snap = await _db.collection('studentIds').doc(id).get();
      return snap.data()?['email'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> register({
    required String studentId,
    required String email,
    required String password,
    required String fullName,
    required String major,
    required int year,
  }) async {
    final id = studentId.trim();
    final mail = email.trim().toLowerCase();

    // Is this student ID already used?
    if (await _emailForId(id) != null) {
      throw const AppMessage(
          'This student ID is already registered. Try signing in.');
    }

    final cred = await _auth.createUserWithEmailAndPassword(
      email: mail,
      password: password,
    );
    final uid = cred.user!.uid;

    try {
      await cred.user!.updateDisplayName(fullName.trim());

      // Save the profile and the ID -> email link together
      final batch = _db.batch();
      batch.set(_db.collection('studentIds').doc(id), {
        'email': mail,
        'uid': uid,
      });
      batch.set(_db.collection('users').doc(uid), {
        'fullName': fullName.trim(),
        'studentId': id,
        'major': major,
        'year': year,
        'canTeach': <String>[],
        'wantToLearn': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } catch (e) {
      // If saving failed, remove the new account so the student can retry
      await cred.user!.delete();
      rethrow;
    }
  }

  // The student can sign in with the student ID or with the email
  Future<void> signIn({
    required String idOrEmail,
    required String password,
  }) async {
    final input = idOrEmail.trim();
    final String email;
    if (input.contains('@')) {
      email = input;
    } else {
      email = (await _emailForId(input)) ?? _legacyEmail(input);
    }
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Sends the reset link to the email saved with the account.
  // It never tells whether the account exists (for privacy).
  Future<void> sendResetLink(String idOrEmail) async {
    final input = idOrEmail.trim();
    final String? email =
        input.contains('@') ? input : await _emailForId(input);
    if (email == null) return;
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() => _auth.signOut();

  // Turns Firebase error codes into messages a student can understand
  String friendlyError(Object e) {
    if (e is AppMessage) return e.message;
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'This email is already registered. Try signing in.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Wrong student ID or password. If you have no account yet, create one first.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'network-request-failed':
          return 'No internet connection. Please try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment.';
      }
      return 'Auth error (${e.code}): ${e.message ?? ''}';
    }
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return 'The database rules blocked this action. Check that the latest Firestore rules are published.';
      }
      return 'Firebase error (${e.code}): ${e.message ?? ''}';
    }
    return 'Something went wrong. Please try again.';
  }
}