import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'advisor_service.dart' show kAdvisorModel;

// Makes the guidance report from the answers of the student.
// Only the answers, major, year and skills are sent (no name, email or ID).
class AssessmentService {
  // Keep only normal characters of a skill typed by the student
  String _clean(String s) =>
      s.replaceAll(RegExp(r'[^A-Za-z0-9 &/+#().,-]'), ' ').trim();

  Future<String> createReport({
    required String trackId,
    required List<String> statements, // English version
    required List<int> scores, // 1 to 5
    required String language, // English, Arabic or Turkish
  }) async {
    var major = '';
    var year = 1;
    var canTeach = <String>[];
    var wantToLearn = <String>[];
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final d = doc.data();
        if (d != null) {
          major = (d['major'] ?? '') as String;
          year = (d['year'] as num?)?.toInt() ?? 1;
          canTeach = List<String>.from(d['canTeach'] ?? const []);
          wantToLearn = List<String>.from(d['wantToLearn'] ?? const []);
        }
      } catch (_) {
        // the report can still be made without the profile
      }
    }

    final answers = StringBuffer();
    for (var i = 0; i < statements.length; i++) {
      answers.writeln('${i + 1}. ${statements[i]} -> ${scores[i]}');
    }

    final task = trackId == 'career'
        ? 'Write a career readiness and soft skills report with 3 parts: '
            '1) Your strengths (3 points), 2) Skills to improve (3 points), '
            '3) Next steps for this month (3 practical steps).'
        : 'Write a role and path compatibility report with 3 parts: '
            '1) The 3 careers or roles that fit this student best (for each '
            'one, the role name and one sentence about why), 2) Skills to '
            'build for these roles (3 points), 3) How to start (3 practical '
            'steps).';

    final prompt = 'Student profile: major $major, year $year of university. '
        'Skills the student can teach: ${canTeach.map(_clean).join(', ')}. '
        'Skills the student wants to learn: '
        '${wantToLearn.map(_clean).join(', ')}.\n'
        'Self-rating answers (1 = strongly disagree, 5 = strongly agree):\n'
        '$answers\n'
        '$task Base it on these answers and the profile, and be specific to '
        'the student\'s major. Write the whole report in $language. Put each '
        'part title on its own line, and use "-" for points. Use plain text '
        'only, no markdown symbols like ** or #. Keep it under 230 words. '
        'Do not invent facts about the student.';

    final model = FirebaseAI.googleAI().generativeModel(
      model: kAdvisorModel,
      systemInstruction: Content.system(
          'You are the AI Career Advisor inside Jisr, an app for university '
          'students. You write short, kind and practical guidance reports.'),
    );
    final response = await model
        .generateContent([Content.text(prompt)])
        .timeout(const Duration(seconds: 60));

    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty report from the model');
    }
    return text.trim();
  }
}