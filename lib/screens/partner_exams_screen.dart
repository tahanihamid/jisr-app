import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/partner_exams.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'partner_offers_screen.dart';

// Step 1: choose the exam subject. Below it: the student's own requests.
class PartnerExamsScreen extends StatelessWidget {
  const PartnerExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: context.appBg,
      appBar:
          AppBar(title: Text(context.tr('partner_exams')), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- my requests (live from Firestore)
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('examRequests')
                .where('userId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snap) {
              final docs = snap.data?.docs.toList() ?? [];
              if (docs.isEmpty) return const SizedBox.shrink();
              docs.sort((a, b) {
                final ta = a.data()['createdAt'] as Timestamp?;
                final tb = b.data()['createdAt'] as Timestamp?;
                if (ta == null) return -1;
                if (tb == null) return 1;
                return tb.compareTo(ta);
              });
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('my_requests'),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: context.mainText)),
                  const SizedBox(height: 8),
                  for (final d in docs) _requestTile(context, d.data()),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
          Text(context.tr('choose_exam'),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.mainText)),
          const SizedBox(height: 4),
          Text(context.tr('choose_exam_sub'),
              style: TextStyle(color: context.subText, fontSize: 13)),
          const SizedBox(height: 12),
          for (final s in kPartnerSubjects)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => PartnerOffersScreen(subject: s)),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: context.isDarkTheme
                            ? Colors.white12
                            : Colors.black12),
                  ),
                  child: Row(children: [
                    CircleAvatar(
                      backgroundColor:
                          Colors.orange.shade800.withValues(alpha: 0.15),
                      child: Icon(s.icon, color: Colors.orange.shade800),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.td(s.title),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: context.mainText)),
                          const SizedBox(height: 3),
                          Text(
                              '${context.td(s.subtitle)}\n${context.trf('offices_from', {
                                    'n': s.offices.length,
                                    'p': s.offices
                                        .map((o) => o.price)
                                        .reduce((a, b) => a < b ? a : b),
                                  })}',
                              style: TextStyle(
                                  fontSize: 12, color: context.subText)),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded,
                        size: 16, color: context.subText),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _requestTile(BuildContext context, Map<String, dynamic> r) {
    final status = (r['status'] ?? 'pending') as String;
    final approved = status == 'approved';
    final color = approved ? Colors.green : Colors.orange.shade800;
    final examDate = r['examDate'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.softBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(approved ? Icons.check_circle : Icons.hourglass_top_rounded,
            color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.td('${r['subject']}'),
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: context.mainText)),
              Text(
                  approved
                      ? '${context.tr('approved')} \u2022 ${r['office']}${examDate != null ? ' \u2022 $examDate' : ''}'
                      : '${context.tr('under_review')} \u2022 ${r['office']}',
                  style: TextStyle(fontSize: 12, color: context.subText)),
            ],
          ),
        ),
      ]),
    );
  }
}