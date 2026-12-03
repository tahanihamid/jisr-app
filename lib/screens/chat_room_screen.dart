import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/connection_service.dart';
import '../theme/colors.dart';

// A real chat between two students. Messages are saved in Firestore.
class ChatRoomScreen extends StatefulWidget {
  final String connectionId;
  final String peerName;
  const ChatRoomScreen(
      {super.key, required this.connectionId, required this.peerName});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _service = ConnectionService();
  final _controller = TextEditingController();
  late final Stream<Connection?> _connection = _service.watchWith(
      widget.connectionId
          .split('_')
          .firstWhere((u) => u != _service.me, orElse: () => ''));
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messages =
      _service.messages(widget.connectionId);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    try {
      await _service.sendMessage(widget.connectionId, text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('msg_failed'))));
    }
  }

  Future<void> _confirmBlock() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('block_title')),
        content: Text(ctx.tr('block_body')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('stay_cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('block'),
                  style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) await _service.block(widget.connectionId);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Connection?>(
      stream: _connection,
      builder: (context, connSnap) {
        final conn = connSnap.data;
        final status = conn?.status ?? 'accepted';
        final iBlocked = status == 'blocked' && conn?.blockedBy == _service.me;

        return Scaffold(
          backgroundColor: context.appBg,
          appBar: AppBar(
            title: Text(widget.peerName),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'block') _confirmBlock();
                  if (v == 'unblock') _service.unblock(widget.connectionId);
                },
                itemBuilder: (_) => [
                  if (iBlocked)
                    PopupMenuItem(
                        value: 'unblock', child: Text(context.tr('unblock')))
                  else if (status == 'accepted')
                    PopupMenuItem(
                        value: 'block', child: Text(context.tr('block'))),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(child: _messageList()),
              if (status == 'accepted') _inputBar() else _closedBar(iBlocked),
            ],
          ),
        );
      },
    );
  }

  Widget _messageList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _messages,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Text(context.tr('msg_failed'),
                  style: TextStyle(color: context.subText)));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return Center(
              child: Text(context.tr('chat_empty'),
                  style: TextStyle(color: context.subText)));
        }
        return ListView.builder(
          reverse: true, // the newest message is at the bottom
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final m = docs[i].data();
            final mine = m['from'] == _service.me;
            return Align(
              alignment: mine
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75),
                decoration: BoxDecoration(
                  color: mine ? brandColor : context.softBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${m['text'] ?? ''}',
                  style: TextStyle(
                      height: 1.35,
                      color: mine ? Colors.white : context.mainText),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _inputBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: TextStyle(color: context.mainText),
                decoration: InputDecoration(
                  hintText: context.tr('chat_hint'),
                  hintStyle: TextStyle(color: context.subText),
                  filled: true,
                  fillColor: context.softBg,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: brandColor,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _send,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shown instead of the input box when the chat is blocked
  Widget _closedBar(bool iBlocked) {
    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        color: context.softBg,
        child: Text(
          iBlocked ? context.tr('blocked_note') : context.tr('chat_closed'),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.subText, fontSize: 13),
        ),
      ),
    );
  }
}