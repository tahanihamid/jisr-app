import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/connection_service.dart';
import '../services/demo_connections.dart';
import '../theme/colors.dart';
import 'chat_room_screen.dart';
import 'peers_screen.dart' show ChatScreen;

// Requests I got, the students I am connected with, and the requests I sent
class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  final _service = ConnectionService();
  late final Stream<List<Connection>> _stream = _service.myConnections();

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                color: brandColor)),
      );

  Widget _avatar(String name) => CircleAvatar(
        backgroundColor: brandColor.withValues(alpha: 0.15),
        child: Text(name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: brandColor)),
      );

  Widget _card(Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: context.isDarkTheme ? Colors.white12 : Colors.black12),
        ),
        child: child,
      );

  Widget _emptyText() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(context.tr('conn_none'),
            style: TextStyle(fontSize: 13, color: context.subText)),
      );

  // A request that is waiting for my answer
  Widget _received(Connection c) {
    final name = c.otherName(_service.me);
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: _avatar(name),
          title: Text(name,
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: context.mainText)),
          subtitle: Text(context.td(c.otherMajor(_service.me)),
              style: TextStyle(fontSize: 12, color: context.subText)),
        ),
        if (c.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('"${c.note}"',
                style: TextStyle(
                    fontSize: 13, height: 1.4, color: context.mainText)),
          ),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => _service.accept(c.id),
                style: FilledButton.styleFrom(backgroundColor: brandColor),
                child: Text(context.tr('req_accept')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _service.decline(c.id),
                child: Text(context.tr('req_decline')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    ));
  }

  // A student I can chat with
  Widget _connected(Connection c) {
    final name = c.otherName(_service.me);
    final iBlocked = c.status == 'blocked';
    return _card(ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _avatar(name),
      title: Text(name,
          style:
              TextStyle(fontWeight: FontWeight.bold, color: context.mainText)),
      subtitle: Text(
          iBlocked
              ? context.tr('blocked_note')
              : context.td(c.otherMajor(_service.me)),
          style: TextStyle(fontSize: 12, color: context.subText)),
      trailing: Icon(Icons.chat_bubble_outline,
          size: 20, color: iBlocked ? context.subText : brandColor),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                ChatRoomScreen(connectionId: c.id, peerName: name)),
      ),
    ));
  }

  // A sample student (the chat stays on this device)
  Widget _demo(String id, Map<String, String> d) {
    final name = d['name'] ?? '';
    final accepted = d['status'] == 'accepted';
    return _card(ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _avatar(name),
      title: Text(name,
          style:
              TextStyle(fontWeight: FontWeight.bold, color: context.mainText)),
      subtitle: Text(
          accepted
              ? '${context.td(d['major'] ?? '')} • ${context.tr('sample_student')}'
              : context.tr('conn_waiting'),
          style: TextStyle(fontSize: 12, color: context.subText)),
      trailing: accepted
          ? const Icon(Icons.chat_bubble_outline, size: 20, color: brandColor)
          : null,
      onTap: accepted
          ? () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen(peerName: name)),
              )
          : null,
    ));
  }

  // A request I sent (a declined one also shows as waiting)
  Widget _sent(Connection c) {
    final name = c.otherName(_service.me);
    return _card(ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _avatar(name),
      title: Text(name,
          style:
              TextStyle(fontWeight: FontWeight.bold, color: context.mainText)),
      subtitle: Text(context.tr('conn_waiting'),
          style: TextStyle(fontSize: 12, color: context.subText)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar:
          AppBar(title: Text(context.tr('connections_title')), centerTitle: true),
      body: ValueListenableBuilder<Map<String, Map<String, String>>>(
        valueListenable: DemoConnections.state,
        builder: (context, demo, _) => _body(demo),
      ),
    );
  }

  Widget _body(Map<String, Map<String, String>> demo) {
    final me = _service.me;
    final demoAccepted =
        demo.entries.where((e) => e.value['status'] == 'accepted').toList();
    final demoPending =
        demo.entries.where((e) => e.value['status'] == 'pending').toList();
    return StreamBuilder<List<Connection>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
                child: Text(context.tr('msg_failed'),
                    style: TextStyle(color: context.subText)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!.toList()
            ..sort((a, b) => (b.updatedAt ?? DateTime.now())
                .compareTo(a.updatedAt ?? DateTime.now()));

          final received =
              all.where((c) => c.status == 'pending' && c.to == me).toList();
          final connected = all
              .where((c) =>
                  c.status == 'accepted' ||
                  (c.status == 'blocked' && c.blockedBy == me))
              .toList();
          final sent = all
              .where((c) =>
                  c.from == me &&
                  (c.status == 'pending' || c.status == 'declined'))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _title(context.tr('conn_received')),
              if (received.isEmpty) _emptyText(),
              ...received.map(_received),
              _title(context.tr('conn_connected')),
              if (connected.isEmpty && demoAccepted.isEmpty) _emptyText(),
              ...connected.map(_connected),
              ...demoAccepted.map((e) => _demo(e.key, e.value)),
              _title(context.tr('conn_sent')),
              if (sent.isEmpty && demoPending.isEmpty) _emptyText(),
              ...sent.map(_sent),
              ...demoPending.map((e) => _demo(e.key, e.value)),
            ],
          );
        },
    );
  }
}