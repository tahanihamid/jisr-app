import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../l10n/app_strings.dart';
import '../services/advisor_history_service.dart';
import '../services/advisor_service.dart';
import '../theme/colors.dart';

class _AdvisorMessage {
  final String text;
  final bool isUser;
  final bool isGreeting; // the greeting is written when it is shown
  final List<AdvisorPhoto> photos; // photos the student sent (if any)
  final int photoCount; // for old chats (the photos are not saved)

  _AdvisorMessage(
      {required this.text,
      required this.isUser,
      this.isGreeting = false,
      this.photos = const [],
      this.photoCount = 0});
}

class AdvisorScreen extends StatefulWidget {
  const AdvisorScreen({super.key});

  @override
  State<AdvisorScreen> createState() => _AdvisorScreenState();
}

class _AdvisorScreenState extends State<AdvisorScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AdvisorService _advisor = AdvisorService();
  final ImagePicker _picker = ImagePicker();
  final AdvisorHistoryService _history = AdvisorHistoryService();
  String? _chatId; // the saved chat we are in (null = not saved yet)
  bool _loadingChat = true;
  Future<void> _saving = Future.value(); // saves one after another
  bool _waiting = false; // true while Gemini is answering
  final List<AdvisorPhoto> _pending = []; // photos chosen but not sent yet
  static const int _maxPhotos = 4;

  final List<_AdvisorMessage> _messages = [
    _AdvisorMessage(isUser: false, text: '', isGreeting: true),
  ];

  final List<String> _quickPromptKeys = const [
    'adv_p1',
    'adv_p2',
    'adv_p3',
    'adv_p4',
  ];

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  // when the student comes back, the last chat is opened to continue it
  Future<void> _loadLatest() async {
    try {
      final id = await _history.latestChatId();
      if (id != null) await _openChat(id);
    } catch (e) {
      debugPrint('Load chat error: $e');
    }
    if (mounted) setState(() => _loadingChat = false);
  }

  Future<void> _openChat(String id) async {
    final saved = await _history.loadMessages(id);
    await _advisor.continueChat(saved);
    if (!mounted) return;
    setState(() {
      _chatId = id;
      _pending.clear();
      _messages
        ..clear()
        ..add(_AdvisorMessage(isUser: false, text: '', isGreeting: true))
        ..addAll(saved.map((m) => _AdvisorMessage(
            isUser: m.isUser, text: m.text, photoCount: m.photoCount)));
    });
    _scrollToBottom();
  }

  void _newChat() {
    if (_waiting) return;
    _advisor.reset();
    setState(() {
      _chatId = null;
      _pending.clear();
      _messages
        ..clear()
        ..add(_AdvisorMessage(isUser: false, text: '', isGreeting: true));
    });
  }

  // saves a message, the chat is created with the first question
  void _save(String text, bool isUser, {int photoCount = 0}) {
    _saving = _saving.then((_) async {
      try {
        _chatId ??= await _history.createChat(text);
        final id = _chatId;
        if (id == null) return;
        await _history.addMessage(id, text, isUser, photoCount: photoCount);
      } catch (e) {
        debugPrint('Save chat error: $e');
      }
    });
  }

  void _showChats() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      builder: (ctx) => _ChatsSheet(
        history: _history,
        currentId: _chatId,
        onOpen: (id) async {
          if (_waiting) return;
          setState(() => _loadingChat = true);
          try {
            await _openChat(id);
          } catch (e) {
            debugPrint('Open chat error: $e');
          }
          if (mounted) setState(() => _loadingChat = false);
        },
        onDeleted: (id) {
          if (id == _chatId) _newChat();
        },
      ),
    );
  }

  // opens the camera or the gallery and keeps the photos until send
  Future<void> _pickImage(ImageSource source) async {
    final left = _maxPhotos - _pending.length;
    if (left <= 0) return;
    try {
      List<XFile> files;
      if (source == ImageSource.gallery && left > 1) {
        files = await _picker.pickMultiImage(
            maxWidth: 1280, imageQuality: 80, limit: left);
      } else {
        final one = await _picker.pickImage(
            source: source, maxWidth: 1280, imageQuality: 80);
        files = one == null ? [] : [one];
      }
      for (final file in files.take(left)) {
        final bytes = await file.readAsBytes();
        var type = file.mimeType ?? '';
        if (!type.startsWith('image/')) {
          final name = file.name.toLowerCase();
          type = name.endsWith('.png')
              ? 'image/png'
              : name.endsWith('.webp')
                  ? 'image/webp'
                  : 'image/jpeg';
        }
        _pending.add(AdvisorPhoto(bytes, type));
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Pick image error: $e');
    }
  }

  void _showPickSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardBg,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: brandColor),
              title: Text(ctx.tr('adv_camera'),
                  style: TextStyle(color: ctx.mainText)),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: brandColor),
              title: Text(ctx.tr('adv_gallery'),
                  style: TextStyle(color: ctx.mainText)),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(ctx.tr('adv_img_note'),
                  style: TextStyle(fontSize: 12, color: ctx.subText)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage(String text) async {
    final photos = List<AdvisorPhoto>.from(_pending);
    if ((text.trim().isEmpty && photos.isEmpty) || _waiting) return;
    final question =
        text.trim().isEmpty ? context.tr('adv_img_default') : text.trim();

    setState(() {
      _messages
          .add(_AdvisorMessage(isUser: true, text: question, photos: photos));
      _pending.clear();
      _waiting = true;
    });
    _save(question, true, photoCount: photos.length);
    _messageController.clear();
    _scrollToBottom();

    String answer;
    try {
      answer = await _advisor.ask(question, photos: photos);
    } catch (e) {
      // no internet or daily limit reached: use the short built-in tips
      debugPrint('Advisor error: $e');
      answer = photos.isNotEmpty ? trNow('adv_img_fail') : _generateResponse(question);
    }

    _save(answer, false);
    if (!mounted) return;
    setState(() {
      _messages.add(_AdvisorMessage(isUser: false, text: answer));
      _waiting = false;
    });
    _scrollToBottom();
  }

  String _generateResponse(String input) {
    final lower = input.toLowerCase();

    // true if the text has one of these words (English, Arabic, Turkish)
    bool has(List<String> words) => words.any(lower.contains);

    if (has(['communication', 'speak', 'listen', 'تواصل', 'تحدث', 'letişim', 'konuş'])) {
      return trNow('adv_r_comm');
    } else if (has(['time', 'productivity', 'manage', 'وقت', 'إنتاج', 'zaman', 'verim'])) {
      return trNow('adv_r_time');
    } else if (has(['leadership', 'team', 'collaboration', 'قيادة', 'فريق', 'جماعي', 'liderlik', 'takım'])) {
      return trNow('adv_r_lead');
    } else if (has(['interview', 'cv', 'job', 'مقابل', 'سيرة', 'وظيف', 'mülakat'])) {
      return trNow('adv_r_job');
    }
    return trNow('adv_r_general');
  }

  // first word of the student's name (for the greeting)
  String _firstName() {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? '';
    return name.trim().split(' ').first;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDarkTheme ? Colors.white24 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: context.appBg,
      body: Column(
        children: [
          if (_loadingChat)
            const LinearProgressIndicator(minHeight: 2, color: brandColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: _showChats,
                  icon: const Icon(Icons.history, size: 18),
                  label: Text(context.tr('adv_history')),
                  style: TextButton.styleFrom(foregroundColor: brandColor),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _waiting ? null : _newChat,
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: Text(context.tr('adv_new_chat')),
                  style: TextButton.styleFrom(foregroundColor: brandColor),
                ),
              ],
            ),
          ),
          if (_messages.length <= 1)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: brandColor.withValues(alpha: 0.08),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('adv_explore'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: brandColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _quickPromptKeys.map((key) {
                        final prompt = context.tr(key);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(
                              prompt,
                              style: TextStyle(
                                  fontSize: 12, color: context.mainText),
                            ),
                            backgroundColor: context.cardBg,
                            side: BorderSide(color: borderColor),
                            onPressed: () => _sendMessage(prompt),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_waiting ? 1 : 0),
              itemBuilder: (context, index) {
                // small loader while the answer is coming
                if (index == _messages.length) {
                  return const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: brandColor),
                      ),
                    ),
                  );
                }
                final msg = _messages[index];

                return Align(
                  alignment: msg.isUser
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    constraints: const BoxConstraints(maxWidth: 300),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: msg.isUser ? brandColor : context.cardBg,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(14),
                        topRight: const Radius.circular(14),
                        bottomLeft: Radius.circular(msg.isUser ? 14 : 2),
                        bottomRight: Radius.circular(msg.isUser ? 2 : 14),
                      ),
                      border: (!msg.isUser && context.isDarkTheme)
                          ? Border.all(color: Colors.white12)
                          : null,
                      boxShadow: context.isDarkTheme
                          ? null
                          : const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (msg.photos.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: msg.photos.map((p) {
                                // one photo is bigger, several are small
                                final size = msg.photos.length == 1 ? 200.0 : 100.0;
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(p.bytes,
                                      width: size,
                                      height: msg.photos.length == 1 ? null : size,
                                      fit: BoxFit.cover),
                                );
                              }).toList(),
                            ),
                          ),
                        Text(
                          msg.isGreeting
                              ? context.trf(
                                  'adv_greeting', {'name': _firstName()})
                              : msg.text,
                          style: TextStyle(
                            color: msg.isUser ? Colors.white : context.mainText,
                            fontSize: 14,
                            height: 1.35,
                          ),
                        ),
                        // old chat: photos are not saved, only the number
                        if (msg.photoCount > 0 && msg.photos.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.photo_outlined,
                                    size: 14, color: Colors.white70),
                                const SizedBox(width: 4),
                                Text(
                                  context.trf(
                                      'adv_photos_n', {'n': msg.photoCount}),
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.cardBg,
              boxShadow: context.isDarkTheme
                  ? null
                  : const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, -2),
                      ),
                    ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // small previews of the chosen photos
                  if (_pending.isNotEmpty)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 6),
                        child: Wrap(
                          spacing: 10,
                          children: [
                            for (var i = 0; i < _pending.length; i++)
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.memory(_pending[i].bytes,
                                        width: 64, height: 64, fit: BoxFit.cover),
                                  ),
                                  Positioned(
                                    top: -6,
                                    right: -6,
                                    child: GestureDetector(
                                      onTap: () =>
                                          setState(() => _pending.removeAt(i)),
                                      child: Tooltip(
                                        message: context.tr('adv_img_remove'),
                                        child: const CircleAvatar(
                                          radius: 10,
                                          backgroundColor: Colors.black54,
                                          child: Icon(Icons.close,
                                              size: 12, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                children: [
                  IconButton(
                    tooltip: context.tr('adv_attach'),
                    icon: const Icon(Icons.add_photo_alternate_outlined,
                        color: brandColor),
                    onPressed: (_waiting || _pending.length >= _maxPhotos)
                        ? null
                        : _showPickSheet,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendMessage,
                      style: TextStyle(color: context.mainText),
                      decoration: InputDecoration(
                        hintText: context.tr('adv_hint'),
                        hintStyle:
                            TextStyle(fontSize: 13, color: context.subText),
                        filled: true,
                        fillColor: context.softBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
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
                    radius: 20,
                    child: IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () => _sendMessage(_messageController.text),
                    ),
                  ),
                ],
              ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// list of the saved chats (opens from the Chats button)
class _ChatsSheet extends StatefulWidget {
  final AdvisorHistoryService history;
  final String? currentId;
  final void Function(String id) onOpen;
  final void Function(String id) onDeleted;

  const _ChatsSheet({
    required this.history,
    required this.currentId,
    required this.onOpen,
    required this.onDeleted,
  });

  @override
  State<_ChatsSheet> createState() => _ChatsSheetState();
}

class _ChatsSheetState extends State<_ChatsSheet> {
  late Future<List<AdvisorChatInfo>> _future = widget.history.listChats();

  Future<void> _delete(AdvisorChatInfo chat) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ctx.tr('adv_delete_chat')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('adv_delete_no')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('adv_delete_yes'),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await widget.history.deleteChat(chat.id);
    widget.onDeleted(chat.id);
    if (!mounted) return;
    setState(() => _future = widget.history.listChats());
  }

  String _date(DateTime? d) =>
      d == null ? '' : '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6),
        child: FutureBuilder<List<AdvisorChatInfo>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 120,
                child: Center(
                    child: CircularProgressIndicator(color: brandColor)),
              );
            }
            final chats = snap.data ?? [];
            if (chats.isEmpty) {
              return SizedBox(
                height: 120,
                child: Center(
                  child: Text(context.tr('adv_no_chats'),
                      style: TextStyle(color: context.subText)),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              itemCount: chats.length,
              itemBuilder: (context, i) {
                final chat = chats[i];
                final current = chat.id == widget.currentId;
                return ListTile(
                  leading: Icon(Icons.chat_bubble_outline,
                      color: current ? brandColor : context.subText),
                  title: Text(
                    chat.title.isEmpty ? '...' : chat.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.mainText,
                      fontWeight: current ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(_date(chat.updatedAt),
                      style: TextStyle(fontSize: 12, color: context.subText)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: context.subText,
                    onPressed: () => _delete(chat),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onOpen(chat.id);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}