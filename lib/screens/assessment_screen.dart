import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/assessment_questions.dart';
import '../l10n/app_strings.dart';
import '../services/assessment_service.dart';
import '../theme/colors.dart';

// A guidance assessment: the student rates 10 statements, then gets a report.
// trackId is 'career' (soft skills) or 'path' (role compatibility).
class AssessmentScreen extends StatefulWidget {
  final String trackId;
  const AssessmentScreen({super.key, required this.trackId});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

enum _Step { loading, intro, questions, analyzing, report, failed }

class _AssessmentScreenState extends State<AssessmentScreen> {
  _Step _step = _Step.loading;
  int _index = 0;
  late final List<int> _scores;
  String _report = '';
  DateTime? _savedAt;

  List<String> get _english => kAssessmentStatements[widget.trackId]!['en']!;

  @override
  void initState() {
    super.initState();
    _scores = List<int>.filled(_english.length, 0);
    _loadSaved();
  }

  DocumentReference<Map<String, dynamic>> get _userDoc => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  // If the student already did this assessment, show the saved report
  Future<void> _loadSaved() async {
    try {
      final doc = await _userDoc.get();
      final saved = doc.data()?['assessments']?[widget.trackId];
      if (saved is Map && (saved['report'] ?? '') != '') {
        _report = saved['report'] as String;
        final ts = saved['date'];
        _savedAt = ts is Timestamp ? ts.toDate() : null;
        if (mounted) setState(() => _step = _Step.report);
        return;
      }
    } catch (_) {
      // no saved report, we start from the beginning
    }
    if (mounted) setState(() => _step = _Step.intro);
  }

  void _start() {
    _scores.fillRange(0, _scores.length, 0);
    setState(() {
      _index = 0;
      _step = _Step.questions;
    });
  }

  void _answer(int score) {
    _scores[_index] = score;
    if (_index < _scores.length - 1) {
      setState(() => _index++);
    } else {
      _analyze();
    }
  }

  String get _languageName {
    switch (languageNotifier.value) {
      case 'ar':
        return 'Arabic';
      case 'tr':
        return 'Turkish';
    }
    return 'English';
  }

  Future<void> _analyze() async {
    setState(() => _step = _Step.analyzing);
    try {
      final text = await AssessmentService().createReport(
        trackId: widget.trackId,
        statements: _english,
        scores: _scores,
        language: _languageName,
      );
      _report = text;
      _savedAt = DateTime.now();
      try {
        await _userDoc.set({
          'assessments': {
            widget.trackId: {
              'report': text,
              'date': FieldValue.serverTimestamp(),
            }
          }
        }, SetOptions(merge: true));
      } catch (_) {
        // the report is still shown even if saving fails
      }
      if (mounted) setState(() => _step = _Step.report);
    } catch (e) {
      debugPrint('Assessment error: $e');
      if (mounted) setState(() => _step = _Step.failed);
    }
  }

  String get _title =>
      context.tr(widget.trackId == 'career' ? 'guid_m1' : 'guid_m2');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(
        title: Text(_title, style: const TextStyle(fontSize: 16)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: switch (_step) {
          _Step.loading => const Center(child: CircularProgressIndicator()),
          _Step.intro => _intro(),
          _Step.questions => _question(),
          _Step.analyzing => _message(null, context.tr('as_analyzing')),
          _Step.report => _reportView(),
          _Step.failed => _failedView(),
        },
      ),
    );
  }

  Widget _message(IconData? icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == null)
              const CircularProgressIndicator()
            else
              Icon(icon, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.subText, height: 1.4)),
          ],
        ),
      ),
    );
  }

  Widget _bigButton(String label, VoidCallback onTap) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
            backgroundColor: brandColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12))),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _intro() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(
            widget.trackId == 'career'
                ? Icons.psychology_outlined
                : Icons.hub_outlined,
            size: 56,
            color: brandColor),
        const SizedBox(height: 16),
        Text(_title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.mainText)),
        const SizedBox(height: 16),
        Text(context.tr('as_intro'),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.subText, height: 1.5)),
        const SizedBox(height: 28),
        _bigButton(context.tr('start_test'), _start),
      ],
    );
  }

  Widget _question() {
    final statements =
        kAssessmentStatements[widget.trackId]![languageNotifier.value] ??
            _english;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              context.trf('question_of',
                  {'a': _index + 1, 'b': statements.length}),
              style: TextStyle(
                  color: context.subText, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (_index + 1) / statements.length,
              minHeight: 6,
              color: brandColor,
              backgroundColor: context.softBg,
            ),
          ),
          const SizedBox(height: 28),
          Text(statements[_index],
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1.35,
                  color: context.mainText)),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                for (var score = 5; score >= 1; score--)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _answer(score),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: context.isDarkTheme
                                  ? Colors.white12
                                  : Colors.black12),
                        ),
                        child: Row(children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor:
                                brandColor.withValues(alpha: 0.12),
                            child: Text('$score',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: brandColor)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(context.tr('as_scale_$score'),
                                style: TextStyle(
                                    color: context.mainText, fontSize: 15)),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportView() {
    final d = _savedAt;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(children: [
          const Icon(Icons.auto_awesome, color: brandColor),
          const SizedBox(width: 8),
          Text(context.tr('as_report_title'),
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.mainText)),
        ]),
        if (d != null) ...[
          const SizedBox(height: 4),
          Text(
              context.trf('as_saved_on',
                  {'d': '${d.day}/${d.month}/${d.year}'}),
              style: TextStyle(fontSize: 12, color: context.subText)),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: context.isDarkTheme ? Colors.white12 : Colors.black12),
          ),
          child: SelectableText(_report,
              style:
                  TextStyle(fontSize: 14, height: 1.6, color: context.mainText)),
        ),
        const SizedBox(height: 20),
        _bigButton(context.tr('as_retake'), _start),
      ],
    );
  }

  Widget _failedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(context.tr('as_failed'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.mainText, height: 1.4)),
            const SizedBox(height: 16),
            _bigButton(context.tr('try_again'), _analyze),
          ],
        ),
      ),
    );
  }
}