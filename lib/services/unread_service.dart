import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'connection_service.dart';

// Tells me which chats have a new message I did not read yet.
// It watches the last message of every chat and compares it with the
// time I last opened that chat (saved on this device).
class UnreadService {
  UnreadService._();
  static final UnreadService instance = UnreadService._();

  // ids of the chats with a new message
  final ValueNotifier<Set<String>> unread = ValueNotifier<Set<String>>({});

  final _service = ConnectionService();
  final Map<String, StreamSubscription> _chatSubs = {};
  final Map<String, DocumentSnapshot<Map<String, dynamic>>?> _last = {};
  final Map<String, int> _seen = {};
  StreamSubscription? _connSub;
  String? _openChat; // the chat that is open right now

  Future<void> start() async {
    if (_connSub != null) return;
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith('seen_'))) {
      _seen[k.substring(5)] = prefs.getInt(k) ?? 0;
    }
    _connSub = _service.myConnections().listen((list) {
      final ids = list.where((c) => c.status == 'accepted').map((c) => c.id);
      final wanted = ids.toSet();
      // stop watching chats that are not accepted anymore
      for (final id in _chatSubs.keys.toList()) {
        if (!wanted.contains(id)) {
          _chatSubs.remove(id)?.cancel();
          _last.remove(id);
        }
      }
      for (final id in wanted) {
        if (_chatSubs.containsKey(id)) continue;
        _chatSubs[id] = FirebaseFirestore.instance
            .collection('connections')
            .doc(id)
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .limit(1)
            .snapshots()
            .listen((snap) {
          _last[id] = snap.docs.isEmpty ? null : snap.docs.first;
          _refresh();
        }, onError: (_) {});
      }
      _refresh();
    }, onError: (_) {});
  }

  void _refresh() {
    final now = <String>{};
    _last.forEach((id, doc) {
      if (doc == null || id == _openChat) return;
      final m = doc.data();
      final ts = m?['createdAt'];
      if (m == null || ts is! Timestamp) return;
      if (m['from'] == _service.me) return; // my own message
      if (ts.millisecondsSinceEpoch > (_seen[id] ?? 0)) now.add(id);
    });
    unread.value = now;
  }

  // I opened a chat (or I am inside it): it counts as read
  Future<void> markSeen(String id) async {
    _seen[id] = DateTime.now().millisecondsSinceEpoch;
    _refresh();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('seen_$id', _seen[id]!);
  }

  void chatOpened(String id) {
    _openChat = id;
    markSeen(id);
  }

  void chatClosed(String id) {
    if (_openChat == id) _openChat = null;
    markSeen(id);
  }

  // on log out
  void stop() {
    _connSub?.cancel();
    _connSub = null;
    for (final s in _chatSubs.values) {
      s.cancel();
    }
    _chatSubs.clear();
    _last.clear();
    unread.value = {};
  }
}
