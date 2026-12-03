import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'partner_exams_screen.dart';
import 'quiz_subjects_screen.dart';
import 'assessment_screen.dart';

class _AssessmentTrack {
  final String badgeText;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> details;
  final String buttonLabel;
  final VoidCallback onTap;

  const _AssessmentTrack({
    required this.badgeText,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.details,
    required this.buttonLabel,
    required this.onTap,
  });
}

class AssessmentsScreen extends StatelessWidget {
  const AssessmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tracks = [
      _AssessmentTrack(
        badgeText: context.tr('guid_badge'),
        badgeColor: Colors.deepPurple,
        title: context.tr('guid_title'),
        subtitle: context.tr('guid_sub'),
        icon: Icons.explore_outlined,
        details: [
          context.tr('guid_d1'),
          context.tr('guid_d2'),
          context.tr('guid_d3'),
        ],
        buttonLabel: context.tr('guid_btn'),
        onTap: () => _showGuidanceModal(context),
      ),
      _AssessmentTrack(
        badgeText: context.tr('verified_badge'),
        badgeColor: Colors.green,
        title: context.tr('verified_title'),
        subtitle: context.tr('verified_sub'),
        icon: Icons.verified_outlined,
        details: [
          context.tr('verified_d1'),
          context.tr('verified_d2'),
          context.tr('verified_d3'),
        ],
        buttonLabel: context.tr('verified_btn'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizSubjectsScreen()),
        ),
      ),
      _AssessmentTrack(
        badgeText: context.tr('paid_badge'),
        badgeColor: Colors.orange.shade800,
        title: context.tr('paid_title'),
        subtitle: context.tr('paid_sub'),
        icon: Icons.business_center_outlined,
        details: [
          context.tr('paid_d1'),
          context.tr('paid_d2'),
          context.tr('paid_d3'),
        ],
        buttonLabel: context.tr('paid_btn'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PartnerExamsScreen()),
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: context.appBg,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: brandColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: brandColor,
                  radius: 24,
                  child: Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('skills_eval'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: context.mainText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('skills_eval_sub'),
                        style:
                            TextStyle(fontSize: 12, color: context.subText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('testing_tracks'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.mainText,
            ),
          ),
          const SizedBox(height: 12),
          ...tracks.map((track) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildTrackCard(context, track),
              )),
        ],
      ),
    );
  }

  Widget _buildTrackCard(BuildContext context, _AssessmentTrack track) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: context.isDarkTheme ? Border.all(color: Colors.white12) : null,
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: track.badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  track.badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: track.badgeColor,
                  ),
                ),
              ),
              Icon(track.icon, color: brandColor, size: 22),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            track.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.mainText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            track.subtitle,
            style: TextStyle(fontSize: 13, color: context.subText, height: 1.3),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: track.details.map((d) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.softBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  d,
                  style: TextStyle(fontSize: 11, color: context.subText),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: track.onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                track.buttonLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showGuidanceModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ctx.tr('guid_modal_title'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: ctx.mainText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ctx.tr('guid_modal_sub'),
              style: TextStyle(fontSize: 13, color: ctx.subText),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: const Icon(Icons.psychology_outlined,
                  color: Colors.deepPurple),
              title: Text(ctx.tr('guid_m1'),
                  style: TextStyle(color: ctx.mainText)),
              subtitle: Text(
                  ctx.tr('guid_m1s'),
                  style: TextStyle(color: ctx.subText)),
              trailing: Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: ctx.subText),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const AssessmentScreen(trackId: 'career')),
                );
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.hub_outlined, color: Colors.deepPurple),
              title: Text(ctx.tr('guid_m2'),
                  style: TextStyle(color: ctx.mainText)),
              subtitle: Text(
                  ctx.tr('guid_m2s'),
                  style: TextStyle(color: ctx.subText)),
              trailing: Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: ctx.subText),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AssessmentScreen(trackId: 'path')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}