import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// One connection between two students (a request, then a chat)
class Connection {
  final String id;
  final List<String> users;
  final String from; // who sent the request
  final String to; // who got the request
  final String status; // pending, accepted, declined or blocked
  final String fromName;
  final String toName;
  final String fromMajor;
  final String toMajor;
  final String note;
  final String blockedBy;
  final DateTime? updatedAt;

  Connection({
    required this.id,
    required this.users,
    required this.from,
    required this.to,
    required this.status,
    required this.fromName,
    required this.toName,
    required this.fromMajor,
    required this.toMajor,
    required this.note,
    required this.blockedBy,
    required this.updatedAt,
  });

  factory Connection.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final ts = m['updatedAt'];
    return Connection(
      id: d.id,
      users: List<String>.from(m['users'] ?? const []),
      from: (m['from'] ?? '') as String,
      to: (m['to'] ?? '') as String,
      status: (m['status'] ?? 'pending') as String,
      fromName: (m['fromName'] ?? '') as String,
      toName: (m['toName'] ?? '') as String,
      fromMajor: (m['fromMajor'] ?? '') as String,
      toMajor: (m['toMajor'] ?? '') as String,
      note: (m['note'] ?? '') as String,
      blockedBy: (m['blockedBy'] ?? '') as String,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  // The other student, seen from my side
  String otherName(String me) => me == from ? toName : fromName;
  String otherMajor(String me) => me == from ? toMajor : fromMajor;
}

class ConnectionService {
  final _db = FirebaseFirestore.instance;

  String get me => FirebaseAuth.instance.currentUser!.uid;

  // Same id for both students, so there is only one document for the pair
  static String idFor(String a, String b) =>
      a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  DocumentReference<Map<String, dynamic>> _doc(String id) =>
      _db.collection('connections').doc(id);

  // All my connections (live)
  Stream<List<Connection>> myConnections() => _db
      .collection('connections')
      .where('users', arrayContains: me)
      .snapshots()
      .map((s) => s.docs.map(Connection.fromDoc).toList());

  // How many requests are waiting for my answer (for the red number)
  Stream<int> pendingForMe() => myConnections().map(
      (list) => list.where((c) => c.status == 'pending' && c.to == me).length);

  // The connection between me and one student (null if there is none)
  Stream<Connection?> watchWith(String peerId) =>
      _doc(idFor(me, peerId)).snapshots().map(
            (d) => d.exists ? Connection.fromDoc(d) : null,
          );

  Future<void> sendRequest({
    required String peerId,
    required String peerName,
    required String peerMajor,
    String note = '',
  }) async {
    final profile = await _db.collection('users').doc(me).get();
    final data = profile.data() ?? {};
    await _doc(idFor(me, peerId)).set({
      'users': [me, peerId],
      'from': me,
      'to': peerId,
      'status': 'pending',
      'fromName': (data['fullName'] ?? '') as String,
      'fromMajor': (data['major'] ?? '') as String,
      'toName': peerName,
      'toMajor': peerMajor,
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> accept(String id) => _doc(id).update({
        'status': 'accepted',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> decline(String id) => _doc(id).update({
        'status': 'declined',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> block(String id) => _doc(id).update({
        'status': 'blocked',
        'blockedBy': me,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> unblock(String id) => _doc(id).update({
        'status': 'accepted',
        'blockedBy': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // Messages of one chat. Newest first, the list is shown upside down.
  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String id) => _doc(id)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .snapshots();

  Future<void> sendMessage(String id, String text) =>
      _doc(id).collection('messages').add({
        'from': me,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

  // a small photo inside the chat (kept in the message itself, no Storage needed)
  Future<void> sendPhoto(String id, Uint8List bytes) =>
      _doc(id).collection('messages').add({
        'from': me,
        'text': '',
        'image': Blob(bytes),
        'createdAt': FieldValue.serverTimestamp(),
      });

  // delete one of my own messages
  Future<void> deleteMessage(String id, String messageId) =>
      _doc(id).collection('messages').doc(messageId).delete();

  // I read the chat: save the time, so the other student sees "Seen"
  Future<void> markRead(String id) => _doc(id)
      .collection('reads')
      .doc(me)
      .set({'at': FieldValue.serverTimestamp()});

  // When the other student last read the chat (null if never)
  Stream<DateTime?> peerReadAt(String id, String peerId) => _doc(id)
      .collection('reads')
      .doc(peerId)
      .snapshots()
      .map((d) {
        final t = d.data()?['at'];
        return t is Timestamp ? t.toDate() : null;
      });
}
