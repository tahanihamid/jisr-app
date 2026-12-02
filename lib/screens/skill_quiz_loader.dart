import 'package:flutter/material.dart';

import '../data/quiz_bank.dart';
import '../l10n/app_strings.dart';
import '../services/skill_quiz_service.dart';
import '../theme/colors.dart';
import 'quiz_screen.dart';

// Shown for a few seconds while the test of a skill is being prepared
class SkillQuizLoader extends StatefulWidget {
  final String skill;
  const SkillQuizLoader({super.key, required this.skill});

  @override
  State<SkillQuizLoader> createState() => _SkillQuizLoaderState();
}

class _SkillQuizLoaderState extends State<SkillQuizLoader> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final questions = await SkillQuizService().getQuestions(widget.skill);
      if (!mounted) return;
      // a test for this skill, the code SKL is used in the certificate ID
      final track = QuizTrack(
        code: 'SKL',
        title: widget.skill,
        subtitle: 'Skill test',
        icon: Icons.psychology_outlined,
        questions: const [],
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => QuizScreen(track: track, questions: questions)),
      );
    } catch (e) {
      debugPrint('Skill test error: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.td(widget.skill)), centerTitle: true),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(context.tr('test_prep_failed'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.mainText, height: 1.4)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _load,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: brandColor,
                          foregroundColor: Colors.white),
                      child: Text(context.tr('try_again')),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(context.tr('preparing_test'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.subText)),
                  ],
                ),
        ),
      ),
    );
  }
}