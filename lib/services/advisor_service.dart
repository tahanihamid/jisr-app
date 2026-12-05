import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'advisor_history_service.dart';

// Gemini model name. Change it here if Google renames it.
const String kAdvisorModel = 'gemini-3.5-flash-lite';

// one photo that goes with a question
class AdvisorPhoto {
  final Uint8List bytes;
  final String type; // for example image/jpeg
  AdvisorPhoto(this.bytes, this.type);
}

class AdvisorService {
  ChatSession? _chat;

  // Builds the instructions for the model using the student's profile.
  // Only the first name, major and year are sent (no email or student ID).
  Future<String> _buildInstructions() async {
    var firstName = '';
    var major = '';
    var year = 1;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final data = doc.data();
        if (data != null) {
          firstName = ((data['fullName'] ?? '') as String).trim().split(' ').first;
          major = (data['major'] ?? '') as String;
          year = (data['year'] as num?)?.toInt() ?? 1;
        }
      } catch (_) {
        // no profile: the advisor still works without it
      }
    }

    return 'You are the AI Career Advisor inside Jisr, a mobile app for '
        'university students. Help with study skills, career planning, CV and '
        'interview preparation, time management, communication, teamwork and '
        'general student questions. '
        'The student is $firstName, studying $major, year $year. '
        'Reply in the same language the student writes in (English, Arabic or '
        'Turkish). Keep answers short and practical, under 150 words, in a '
        'friendly tone. Use plain text only, no markdown symbols like ** or #. '
        'If a question is not about studies, career or student life, politely '
        'bring the conversation back to those topics. Do not invent facts. '
        'The student may attach photos (for example a page of notes, an '
        'exercise, a CV or a schedule). Read it and help with what it shows. '
        'Never try to identify a person from a face.';
  }

  Future<ChatSession> _startChat({List<Content>? history}) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: kAdvisorModel,
      systemInstruction: Content.system(await _buildInstructions()),
    );
    return model.startChat(history: history);
  }

  // forgets the old conversation (used for a new chat)
  void reset() {
    _chat = null;
  }

  // Opens an old chat: the model gets the old messages as history, so the
  // student can continue it. Photos are not saved, so only a note is sent.
  Future<void> continueChat(List<SavedAdvisorMessage> saved) async {
    final history = <Content>[];
    for (final m in saved) {
      final wantUser = history.length.isEven; // user, model, user, model...
      if (m.isUser != wantUser) continue;
      var text = m.text;
      if (m.isUser && m.photoCount > 0) {
        text = '$text\n[The student sent ${m.photoCount} photo(s) here.]';
      }
      history.add(wantUser ? Content('user', [TextPart(text)]) : Content.model([TextPart(text)]));
    }
    // the history must end with an answer of the model
    if (history.isNotEmpty && history.length.isOdd) history.removeLast();
    _chat = await _startChat(history: history);
  }

  // Sends one message and returns the answer. The chat keeps the history.
  // Photos can be sent with the message.
  Future<String> ask(String message, {List<AdvisorPhoto> photos = const []}) async {
    _chat ??= await _startChat();
    final content = photos.isEmpty
        ? Content.text(message)
        : Content.multi([
            TextPart(message),
            for (final p in photos) InlineDataPart(p.type, p.bytes),
          ]);
    final response =
        await _chat!.sendMessage(content).timeout(const Duration(seconds: 60));

    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty answer from the model');
    }
    return text.trim();
  }
}