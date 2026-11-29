import 'package:flutter/material.dart';

import '../data/partner_exams.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'exam_apply_screen.dart';

// Step 2: the offices that offer the chosen exam, with price and Apply button
class PartnerOffersScreen extends StatelessWidget {
  final PartnerSubject subject;
  const PartnerOffersScreen({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.td(subject.title)), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('offices_offering'),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.mainText)),
          const SizedBox(height: 12),
          for (final o in subject.offices)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color:
                        context.isDarkTheme ? Colors.white12 : Colors.black12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(o.name,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: context.mainText)),
                      ),
                      Text('\$${o.price}',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: brandColor)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.location_on_outlined,
                        size: 16, color: context.subText),
                    const SizedBox(width: 4),
                    Text(context.td(o.city),
                        style:
                            TextStyle(fontSize: 13, color: context.subText)),
                  ]),
                  const SizedBox(height: 6),
                  Text(context.td(o.details),
                      style: TextStyle(fontSize: 13, color: context.subText)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ExamApplyScreen(subject: subject, office: o),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: brandColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: Text(context.tr('apply'),
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}