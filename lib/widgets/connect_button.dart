import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/peer.dart';
import '../screens/chat_room_screen.dart';
import '../services/connection_service.dart';
import '../services/demo_connections.dart';
import '../theme/colors.dart';

// The button on a student page. It changes with the state of the request:
// send a request -> waiting -> accept or decline -> open chat
class ConnectButton extends StatelessWidget {
  final Peer peer;
  // opens the sample chat (used for the sample students only)
  final VoidCallback? openDemoChat;
  const ConnectButton({super.key, required this.peer, this.openDemoChat});

  Widget _button(BuildContext context, String label, VoidCallback? onTap,
      {IconData icon = Icons.chat_bubble_outline, bool outlined = false}) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon),
              label: Text(label),
              style: OutlinedButton.styleFrom(shape: shape),
            )
          : ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon),
              label: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                foregroundColor: Colors.white,
                shape: shape,
                elevation: 0,
              ),
            ),
    );
  }

  // Ask for a short message (returns null if the student cancels)
  Future<String?> _askNote(BuildContext context) async {
    final ctrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('req_dialog_title')),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          maxLength: 150,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: ctx.tr('req_note_hint'),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('stay_cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: Text(ctx.tr('req_send'))),
        ],
      ),
    );
    ctrl.dispose();
    return note;
  }

  Future<void> _ask(BuildContext context, ConnectionService service) async {
    final note = await _askNote(context);
    if (note == null) return;
    try {
      await service.sendRequest(
        peerId: peer.id,
        peerName: peer.name,
        peerMajor: peer.major,
        note: note,
      );
    } catch (e) {
      debugPrint('Request error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('req_failed'))));
      }
    }
  }

  // Sample students: same buttons, but everything stays on this device
  Widget _demoButton(BuildContext context) {
    return ValueListenableBuilder<Map<String, Map<String, String>>>(
      valueListenable: DemoConnections.state,
      builder: (context, map, _) {
        final status = map[peer.id]?['status'];
        if (status == 'accepted') {
          return _button(
              context, context.tr('req_open_chat'), openDemoChat);
        }
        if (status == 'pending') {
          return _button(context, context.tr('req_sent'), null,
              icon: Icons.hourglass_top_outlined, outlined: true);
        }
        return _button(context, context.tr('req_connect'), () async {
          final note = await _askNote(context);
          if (note != null) DemoConnections.request(peer);
        }, icon: Icons.person_add_alt_1_outlined);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (peer.isDemo) return _demoButton(context);
    final service = ConnectionService();
    return StreamBuilder<Connection?>(
      stream: service.watchWith(peer.id),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 48);
        }
        final c = snap.data;
        final me = service.me;

        // no request yet
        if (c == null) {
          return _button(context, context.tr('req_connect'),
              () => _ask(context, service),
              icon: Icons.person_add_alt_1_outlined);
        }
        // already connected: open the chat
        if (c.status == 'accepted') {
          return _button(
            context,
            context.tr('req_open_chat'),
            () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      ChatRoomScreen(connectionId: c.id, peerName: peer.name)),
            ),
          );
        }
        // blocked
        if (c.status == 'blocked') {
          return c.blockedBy == me
              ? _button(context, context.tr('unblock'),
                  () => service.unblock(c.id),
                  icon: Icons.lock_open_outlined, outlined: true)
              : _button(context, context.tr('req_not_available'), null,
                  icon: Icons.block, outlined: true);
        }
        // I sent the request: it shows as waiting (also when it was declined)
        if (c.from == me) {
          return _button(context, context.tr('req_sent'), null,
              icon: Icons.hourglass_top_outlined, outlined: true);
        }
        // the other student sent me a request: I answer here
        return Row(
          children: [
            Expanded(
              child: _button(context, context.tr('req_accept'),
                  () => service.accept(c.id),
                  icon: Icons.check),
            ),
            if (c.status == 'pending') ...[
              const SizedBox(width: 10),
              Expanded(
                child: _button(context, context.tr('req_decline'),
                    () => service.decline(c.id),
                    icon: Icons.close, outlined: true),
              ),
            ],
          ],
        );
      },
    );
  }
}