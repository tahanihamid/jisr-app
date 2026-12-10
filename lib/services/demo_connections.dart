import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/peer.dart';

// Connections with the SAMPLE students. They only live on this device,
// so the sample students look and behave like the real ones in the app.
class DemoConnections {
  // peer id -> {name, major, status (pending or accepted)}
  static final ValueNotifier<Map<String, Map<String, String>>> state =
      ValueNotifier({});

  static const _key = 'demo_connections';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_key);
    if (text == null) return;
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      state.value = data.map(
        (k, v) => MapEntry(k, Map<String, String>.from(v as Map)),
      );
    } catch (_) {
      // a broken saved value is ignored
    }
  }

  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.value));
  }

  // Send a request to a sample student. Like with a real student,
  // it stays "waiting" until the other side accepts (a sample never does).
  static Future<void> request(Peer p) async {
    state.value = {
      ...state.value,
      p.id: {'name': p.name, 'major': p.major, 'status': 'pending'},
    };
    await _save();
  }
}
