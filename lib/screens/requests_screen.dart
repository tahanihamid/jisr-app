import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/connection_service.dart';
import '../services/demo_connections.dart';
import '../theme/colors.dart';

// All the requests in one place: the ones I got (accept or decline)
// and the ones I sent (waiting for an answer).
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final _service = ConnectionService();
  late final Stream<List<Connection>> _stream = _service.myConnections();

  Widget _request(Connection c) {
    final name = c.otherName(_service.me);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: context.isDarkTheme ? Colors.white12 : Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: brandColor.withValues(alpha: 0.15),
              child: Text(
                  name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: brandColor)),
            ),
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
      ),
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                color: brandColor)),
      );

  Widget _emptyText() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(context.tr('conn_none'),
            style: TextStyle(fontSize: 13, color: context.subText)),
      );

  // a request I sent, it only shows "waiting"
  Widget _sentRow(String name) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: context.isDarkTheme ? Colors.white12 : Colors.black12),
        ),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: brandColor.withValues(alpha: 0.15),
            child: Text(
                name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: brandColor)),
          ),
          title: Text(name,
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: context.mainText)),
          subtitle: Text(context.tr('conn_waiting'),
              style: TextStyle(fontSize: 12, color: context.subText)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final me = _service.me;
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.tr('requests_title')), centerTitle: true),
      body: StreamBuilder<List<Connection>>(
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
          final all = snap.data!;
          final received =
              all.where((c) => c.status == 'pending' && c.to == me).toList();
          // a declined request also shows as waiting for the one who sent it
          final sent = all
              .where((c) =>
                  c.from == me &&
                  (c.status == 'pending' || c.status == 'declined'))
              .toList();
          return ValueListenableBuilder<Map<String, Map<String, String>>>(
            valueListenable: DemoConnections.state,
            builder: (context, demo, _) {
              final demoPending = demo.values
                  .where((d) => d['status'] == 'pending')
                  .toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  _title(context.tr('conn_received')),
                  if (received.isEmpty) _emptyText(),
                  ...received.map(_request),
                  _title(context.tr('conn_sent')),
                  if (sent.isEmpty && demoPending.isEmpty) _emptyText(),
                  ...sent.map((c) => _sentRow(c.otherName(me))),
                  ...demoPending.map((d) => _sentRow(d['name'] ?? '')),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
