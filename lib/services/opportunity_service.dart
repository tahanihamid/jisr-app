import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/opportunities.dart';

// Sends the applications for internships and volunteering.
// The CV is saved inside Firestore because Storage is not free.
class OpportunityService {
  static const int maxCvBytes = 700 * 1024;

  final _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  // my applications (updates by itself)
  Stream<QuerySnapshot<Map<String, dynamic>>> myApplications() => _db
      .collection('opportunityApplications')
      .where('userId', isEqualTo: _uid)
      .snapshots();

  Future<bool> alreadyApplied(String opportunityId) async {
    final snap = await _db
        .collection('opportunityApplications')
        .where('userId', isEqualTo: _uid)
        .get();
    return snap.docs.any((d) => d.data()['opportunityId'] == opportunityId);
  }

  Future<void> apply({
    required Opportunity opp,
    required String fullName,
    required int age,
    required String phone,
    required String note,
    required String cvName,
    required Uint8List cvBytes,
  }) async {
    final user = FirebaseAuth.instance.currentUser!;
    final ref = _db.collection('opportunityApplications').doc();
    final batch = _db.batch();
    batch.set(ref, {
      'userId': user.uid,
      'email': user.email,
      'opportunityId': opp.id,
      'title': opp.title,
      'org': opp.org,
      'kind': opp.kind,
      'fullName': fullName,
      'age': age,
      'phone': phone,
      'note': note,
      'cvName': cvName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    // the CV goes in a separate document so the list loads fast
    batch.set(_db.collection('applicationFiles').doc(ref.id), {
      'userId': user.uid,
      'name': cvName,
      'data': Blob(cvBytes),
    });
    await batch.commit();
  }
}
