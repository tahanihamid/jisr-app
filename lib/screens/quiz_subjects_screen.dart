import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/quiz_bank.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'quiz_screen.dart';

// First step of the test: the student picks the subject, then the test starts.
class QuizSubjectsScreen extends StatefulWidget {
  const QuizSubjectsScreen({super.key});

  @override
  State<QuizSubjectsScreen> createState() => _QuizSubjectsScreenState();
}

class _QuizSubjectsScreenState extends State<QuizSubjectsScreen> {
  String? _major; // the student's major, read from Firestore

  @override
  void initState() {
    super.initState();
    _loadMajor();
  }

  Future<void> _loadMajor() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return;
    setState(() => _major = doc.data()?['major'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    // 3 groups: my major, general subjects, other fields
    final mine = kQuizTracks.where((t) => t.majors.contains(_major)).toList();
    final general = kQuizTracks.where((t) => t.majors.isEmpty).toList();
    final others = kQuizTracks
        .where((t) => t.majors.isNotEmpty && !t.majors.contains(_major))
        .toList();

    return Scaffold(
      backgroundColor: context.appBg,
      appBar:
          AppBar(title: Text(context.tr('choose_subject')), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('choose_subject_sub'),
            style: TextStyle(color: context.subText, height: 1.3),
          ),
          if (mine.isNotEmpty) ...[
            _groupTitle(context.tr('for_your_major'), brandColor),
            ...mine.map(_trackCard),
          ],
          _groupTitle(context.tr('general_skills'), context.subText),
          ...general.map(_trackCard),
          if (others.isNotEmpty) ...[
            _groupTitle(context.tr('other_fields'), context.subText),
            ...others.map(_trackCard),
          ],
        ],
      ),
    );
  }

  Widget _groupTitle(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }

  Widget _trackCard(QuizTrack track) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => QuizScreen(track: track)),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: context.isDarkTheme ? Colors.white12 : Colors.black12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: brandColor.withValues(alpha: 0.12),
                child: Icon(track.icon, color: brandColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.td(track.title),
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.mainText)),
                    const SizedBox(height: 3),
                    Text(context.td(track.subtitle),
                        style:
                            TextStyle(fontSize: 12, color: context.subText)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: context.subText),
            ],
          ),
        ),
      ),
    );
  }
}