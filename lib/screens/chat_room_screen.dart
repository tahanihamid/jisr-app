import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_strings.dart';
import '../services/connection_service.dart';
import '../services/unread_service.dart';
import '../theme/colors.dart';
import 'peer_info_screen.dart';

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
  final _picker = ImagePicker();
  bool _sendingPhoto = false;
  late final Stream<Connection?> _connection = _service.watchWith(
      widget.connectionId
          .split('_')
          .firstWhere((u) => u != _service.me, orElse: () => ''));
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messages =
      _service.messages(widget.connectionId);
  late final String _peerId = widget.connectionId
      .split('_')
      .firstWhere((u) => u != _service.me, orElse: () => '');
  late final Stream<DateTime?> _peerRead =
      _service.peerReadAt(widget.connectionId, _peerId);
  String _lastMarked = ''; // the last message id I marked as read

  @override
  void initState() {
    super.initState();
    UnreadService.instance.chatOpened(widget.connectionId);
    _service.markRead(widget.connectionId).catchError((_) {});
  }

  @override
  void dispose() {
    UnreadService.instance.chatClosed(widget.connectionId);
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

  // camera or gallery, the photo is made small before it is sent
  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(ctx.tr('adv_camera')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(ctx.tr('adv_gallery')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file =
          await _picker.pickImage(source: source, maxWidth: 900, imageQuality: 60);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 600 * 1024) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('chat_photo_big'))));
        return;
      }
      setState(() => _sendingPhoto = true);
      await _service.sendPhoto(widget.connectionId, bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('msg_failed'))));
    } finally {
      if (mounted) setState(() => _sendingPhoto = false);
    }
  }

  // the photo opens big, the student can zoom it
  void _openPhoto(Uint8List bytes) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: InteractiveViewer(child: Image.memory(bytes)),
        ),
      ),
    );
  }

  // open the other student's details
  void _openInfo() {
    final peerId = widget.connectionId
        .split('_')
        .firstWhere((u) => u != _service.me, orElse: () => '');
    if (peerId.isEmpty) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => PeerInfoScreen(peerId: peerId)));
  }

  // details of one message: time, seen or not, and delete (my own only)
  void _showDetails(String messageId, Map<String, dynamic> m, bool mine) {
    final ts = m['createdAt'];
    final sent = ts is Timestamp ? ts.toDate() : null;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule, size: 18, color: ctx.subText),
                  const SizedBox(width: 10),
                  Text(
                      '${ctx.tr('msg_sent')}: ${sent == null ? '...' : _time(sent)}',
                      style: TextStyle(color: ctx.mainText)),
                ],
              ),
              if (mine) ...[
                const SizedBox(height: 14),
                FutureBuilder<DateTime?>(
                  future: _peerRead.first,
                  builder: (context, snap) {
                    final read = snap.data;
                    final seen = read != null &&
                        sent != null &&
                        !read.isBefore(sent);
                    return Row(
                      children: [
                        Icon(Icons.done_all,
                            size: 18, color: seen ? brandColor : ctx.subText),
                        const SizedBox(width: 10),
                        Text(seen ? ctx.tr('seen') : ctx.tr('not_seen'),
                            style: TextStyle(color: ctx.mainText)),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(ctx.tr('msg_delete'),
                      style: const TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDelete(messageId);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(String messageId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('msg_delete_title')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('stay_cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('msg_delete'),
                  style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.deleteMessage(widget.connectionId, messageId);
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
            // like Instagram: tap the name to open their profile
            title: InkWell(
              onTap: _openInfo,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: brandColor.withValues(alpha: 0.2),
                      child: Text(
                        widget.peerName.trim().isEmpty
                            ? '?'
                            : widget.peerName.trim()[0].toUpperCase(),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: brandColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(child: Text(widget.peerName)),
                  ],
                ),
              ),
            ),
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

  // 14:05 for today, 12/12 14:05 for older messages
  String _time(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hm = '${two(t.hour)}:${two(t.minute)}';
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) {
      return hm;
    }
    return '${two(t.day)}/${two(t.month)} $hm';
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
        if (docs.isNotEmpty &&
            docs.first.data()['from'] != _service.me &&
            docs.first.id != _lastMarked) {
          _lastMarked = docs.first.id;
          _service.markRead(widget.connectionId).catchError((_) {});
        }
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
              child: Column(
                crossAxisAlignment:
                    mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  // hold a message to see its details
                  GestureDetector(
                    onLongPress: () => _showDetails(docs[i].id, m, mine),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(
                        color: mine ? brandColor : context.softBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (m['image'] is Blob)
                            GestureDetector(
                              onTap: () =>
                                  _openPhoto((m['image'] as Blob).bytes),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                    (m['image'] as Blob).bytes,
                                    fit: BoxFit.cover),
                              ),
                            ),
                          if ('${m['text'] ?? ''}'.isNotEmpty)
                            Text(
                              '${m['text']}',
                              style: TextStyle(
                                  height: 1.35,
                                  color:
                                      mine ? Colors.white : context.mainText),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // "Seen" only under my last message, when they read it
                  if (mine && i == 0)
                    StreamBuilder<DateTime?>(
                      stream: _peerRead,
                      builder: (context, readSnap) {
                        final read = readSnap.data;
                        final ts = m['createdAt'];
                        final seen = read != null &&
                            ts is Timestamp &&
                            !read.isBefore(ts.toDate());
                        if (!seen) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 6, 2),
                          child: Text(context.tr('seen'),
                              style: TextStyle(
                                  fontSize: 10, color: context.subText)),
                        );
                      },
                    ),
                ],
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
            IconButton(
              icon: const Icon(Icons.add_photo_alternate_outlined, color: brandColor),
              onPressed: _sendingPhoto ? null : _pickPhoto,
            ),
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
