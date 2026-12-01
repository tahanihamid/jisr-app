import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../l10n/app_strings.dart';
import '../services/advisor_service.dart';
import '../theme/colors.dart';

class _AdvisorMessage {
  final String text;
  final bool isUser;
  final bool isGreeting; // the greeting is written when it is shown

  _AdvisorMessage(
      {required this.text, required this.isUser, this.isGreeting = false});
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
  bool _waiting = false; // true while Gemini is answering

  final List<_AdvisorMessage> _messages = [
    _AdvisorMessage(isUser: false, text: '', isGreeting: true),
  ];

  final List<String> _quickPromptKeys = const [
    'adv_p1',
    'adv_p2',
    'adv_p3',
    'adv_p4',
  ];

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _waiting) return;
    final question = text.trim();

    setState(() {
      _messages.add(_AdvisorMessage(isUser: true, text: question));
      _waiting = true;
    });
    _messageController.clear();
    _scrollToBottom();

    String answer;
    try {
      answer = await _advisor.ask(question);
    } catch (e) {
      // no internet or daily limit reached: use the short built-in tips
      debugPrint('Advisor error: $e');
      answer = _generateResponse(question);
    }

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
                    child: Text(
                      msg.isGreeting
                          ? context.trf('adv_greeting', {'name': _firstName()})
                          : msg.text,
                      style: TextStyle(
                        color: msg.isUser ? Colors.white : context.mainText,
                        fontSize: 14,
                        height: 1.35,
                      ),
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
              child: Row(
                children: [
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
            ),
          ),
        ],
      ),
    );
  }
}