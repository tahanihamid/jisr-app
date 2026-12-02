import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/quiz_bank.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';

const int kQuestionsPerTest = 20; // questions picked randomly from the pool
const int kPassPercent = 75; // pass mark
const int kMinutes = 20; // time limit for the whole test

// One question as shown on screen (options already shuffled)
class _Shown {
  final String text;
  final String correct;
  final List<String> options;
  String? picked;
  _Shown(this.text, this.correct, this.options);
}

class QuizScreen extends StatefulWidget {
  final QuizTrack track;
  // questions made for a skill (when empty we use the questions of the track)
  final List<QuizQuestion>? questions;
  const QuizScreen({super.key, required this.track, this.questions});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

enum _Phase { intro, running, result }

class _QuizScreenState extends State<QuizScreen> {
  _Phase _phase = _Phase.intro;
  final List<_Shown> _questions = [];
  int _index = 0;
  int _secondsLeft = kMinutes * 60;
  Timer? _timer;

  // result
  int _score = 0;
  bool _saving = false;
  String? _credentialId;
  String? _saveError;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Pick 20 random questions and shuffle the answers of each one
  void _start() {
    final rnd = Random();
    final pool =
        List<QuizQuestion>.from(widget.questions ?? widget.track.questions)
          ..shuffle(rnd);
    _questions.clear();
    for (final q in pool.take(kQuestionsPerTest)) {
      final options = [q.correct, ...q.wrong]..shuffle(rnd);
      _questions.add(_Shown(q.text, q.correct, options));
    }
    _index = 0;
    _secondsLeft = kMinutes * 60;
    _credentialId = null;
    _saveError = null;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        _finish(); // time is over
      } else {
        setState(() => _secondsLeft--);
      }
    });
    setState(() => _phase = _Phase.running);
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() => _index++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _score = _questions.where((q) => q.picked == q.correct).length;
    setState(() => _phase = _Phase.result);
    if (_percent >= kPassPercent) {
      await _saveCertificate();
    }
  }

  int get _percent => (_score * 100 / _questions.length).round();

  // Passed: write the certificate to Firestore
  Future<void> _saveCertificate() async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final db = FirebaseFirestore.instance;
      final profile = await db.collection('users').doc(user.uid).get();
      final name = (profile.data()?['fullName'] ?? '') as String;
      final number = 10000 + Random().nextInt(90000);
      final id = 'JISR-${widget.track.code}-$number';
      await db.collection('certificates').doc(id).set({
        'credentialId': id,
        'userId': user.uid,
        'studentName': name,
        'major': (profile.data()?['major'] ?? '') as String,
        'title': widget.track.title,
        'issuer': 'Jisr Platform',
        'category': 'skill', // skill / university / volunteering / paid
        'status': 'verified',
        'isInternalApp': true, // given by the Jisr tests
        'roleOrContext': 'Jisr online assessment',
        'score': _percent,
        'date': FieldValue.serverTimestamp(),
      });
      _credentialId = id;
    } catch (e) {
      _saveError = 'error'; // the text is chosen when it is shown
    }
    if (mounted) setState(() => _saving = false);
  }

  // Ask before leaving a running test
  Future<bool> _confirmExit() async {
    if (_phase != _Phase.running) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('leave_title')),
        content: Text(ctx.tr('leave_body')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('stay'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('leave'))),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _phase != _Phase.running,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmExit()) {
          _timer?.cancel();
          nav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: context.appBg,
        appBar: AppBar(
          title: Text(context.td(widget.track.title),
              style: const TextStyle(fontSize: 16)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: switch (_phase) {
            _Phase.intro => _introView(context),
            _Phase.running => _questionView(context),
            _Phase.result => _resultView(context),
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------ intro
  Widget _introView(BuildContext context) {
    Widget rule(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(icon, color: brandColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
                child: Text(text,
                    style: TextStyle(color: context.mainText, fontSize: 14))),
          ]),
        );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(widget.track.icon, size: 56, color: brandColor),
        const SizedBox(height: 16),
        Text(context.td(widget.track.title),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.mainText)),
        const SizedBox(height: 6),
        Text(context.td(widget.track.subtitle),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.subText)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: context.isDarkTheme
                  ? Border.all(color: Colors.white12)
                  : Border.all(color: Colors.black12)),
          child: Column(children: [
            rule(Icons.quiz_outlined,
                context.trf('rule_questions', {'n': kQuestionsPerTest})),
            rule(Icons.timer_outlined,
                context.trf('rule_time', {'n': kMinutes})),
            rule(Icons.check_circle_outline,
                context.trf('rule_pass', {'n': kPassPercent})),
            rule(Icons.workspace_premium_outlined, context.tr('rule_cert')),
            rule(Icons.block, context.tr('rule_noback')),
          ]),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _start,
            style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(context.tr('start_test'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------- question
  Widget _questionView(BuildContext context) {
    final q = _questions[_index];
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    final lowTime = _secondsLeft <= 60;
    final isLast = _index == _questions.length - 1;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                  context.trf('question_of',
                      {'a': _index + 1, 'b': _questions.length}),
                  style: TextStyle(
                      color: context.subText, fontWeight: FontWeight.w600)),
              Row(children: [
                Icon(Icons.timer_outlined,
                    size: 18, color: lowTime ? Colors.red : brandColor),
                const SizedBox(width: 4),
                Text('$mins:$secs',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: lowTime ? Colors.red : context.mainText)),
              ]),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (_index + 1) / _questions.length,
              minHeight: 6,
              color: brandColor,
              backgroundColor: context.softBg,
            ),
          ),
          const SizedBox(height: 24),
          Text(q.text,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                  color: context.mainText)),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              children: q.options.map((option) {
                final selected = q.picked == option;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => q.picked = option),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: selected
                            ? brandColor.withValues(alpha: 0.12)
                            : context.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: selected ? brandColor : Colors.black12,
                            width: selected ? 2 : 1),
                      ),
                      child: Row(children: [
                        Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: selected ? brandColor : context.subText),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Text(option,
                                style: TextStyle(
                                    color: context.mainText, fontSize: 15))),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: q.picked == null ? null : _next,
              style: ElevatedButton.styleFrom(
                  backgroundColor: brandColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: Text(isLast ? context.tr('finish') : context.tr('next'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- result
  Widget _resultView(BuildContext context) {
    final passed = _percent >= kPassPercent;
    final color = passed ? Colors.green : Colors.red;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 10),
        Icon(passed ? Icons.emoji_events_rounded : Icons.refresh_rounded,
            size: 72, color: color),
        const SizedBox(height: 12),
        Text(passed ? context.tr('passed_title') : context.tr('failed_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.mainText)),
        const SizedBox(height: 16),
        Center(
          child: Text('$_percent%',
              style: TextStyle(
                  fontSize: 56, fontWeight: FontWeight.bold, color: color)),
        ),
        Text(
            context.trf('score_line', {
              'a': _score,
              'b': _questions.length,
              'c': kPassPercent,
            }),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.subText)),
        const SizedBox(height: 20),
        if (passed && _saving)
          const Center(child: CircularProgressIndicator()),
        if (passed && _credentialId != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12)),
            child: Text(
                context.trf('cert_added', {'id': _credentialId!}),
                style: TextStyle(color: context.mainText)),
          ),
        if (_saveError != null)
          Text(context.tr('cert_save_err'),
              style: const TextStyle(color: Colors.red)),
        if (!passed)
          Text(
              context.trf('fail_hint', {'n': kPassPercent}),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.subText)),
        const SizedBox(height: 24),
        if (!passed)
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _start,
              style: ElevatedButton.styleFrom(
                  backgroundColor: brandColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: Text(context.tr('try_again'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        const SizedBox(height: 8),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('back_to_tests'))),
      ],
    );
  }
}