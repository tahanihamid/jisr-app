import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';

enum CertCategory { all, experience, skills, academic, volunteering }

enum CertStatus { earned, pending }

class CertificateModel {
  final String title;
  final String organization;
  final String issueDate;
  final String credentialId;
  final CertCategory category;
  final CertStatus status;
  final bool isInternalApp;
  final String roleOrContext;

  const CertificateModel({
    required this.title,
    required this.organization,
    required this.issueDate,
    required this.credentialId,
    required this.category,
    required this.status,
    required this.isInternalApp,
    required this.roleOrContext,
  });
}

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  CertCategory _selectedCategory = CertCategory.all;

  // Sample data for testing the UI (will come from Firestore later)
  final List<CertificateModel> _allCertificates = const [
    CertificateModel(
      title: 'Software Engineering Internship Certificate',
      organization: 'TechVision Solutions',
      issueDate: 'August 2026',
      credentialId: 'EXP-CORP-40192',
      category: CertCategory.experience,
      status: CertStatus.earned,
      isInternalApp: false,
      roleOrContext: '3-Month Full-Stack Engineering Internship',
    ),
    CertificateModel(
      title: 'IT Support & Systems Training',
      organization: 'University Engineering Lab',
      issueDate: 'Applied 3 days ago',
      credentialId: 'PENDING-EXP-1102',
      category: CertCategory.experience,
      status: CertStatus.pending,
      isInternalApp: false,
      roleOrContext: 'Part-time Technical Assistance Track',
    ),
    CertificateModel(
      title: 'Workplace Communication & Pitching',
      organization: 'Jisr Verified Competency Track',
      issueDate: 'October 2026',
      credentialId: 'JISR-SKL-84920',
      category: CertCategory.skills,
      status: CertStatus.earned,
      isInternalApp: true,
      roleOrContext: '20-Scenario Mastery Examination',
    ),
    CertificateModel(
      title: 'UI/UX Visual Prototyping & Design',
      organization: 'Creative Design Studio',
      issueDate: 'Under Verification',
      credentialId: 'PENDING-SKL-3391',
      category: CertCategory.skills,
      status: CertStatus.pending,
      isInternalApp: false,
      roleOrContext: 'Talent & Interface Architecture',
    ),
    CertificateModel(
      title: 'Advanced Web Applications & Architecture',
      organization: 'Istanbul Nişantaşı University',
      issueDate: 'June 2026',
      credentialId: 'UNI-CS-30219',
      category: CertCategory.academic,
      status: CertStatus.earned,
      isInternalApp: false,
      roleOrContext: 'Academic Coursework with High Distinction',
    ),
    CertificateModel(
      title: 'Youth Technology Summit Volunteer Lead',
      organization: 'Community Tech Foundation',
      issueDate: 'July 2026',
      credentialId: 'VOL-TR-99412',
      category: CertCategory.volunteering,
      status: CertStatus.earned,
      isInternalApp: false,
      roleOrContext: 'Event Coordination & Speaker Management',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Filtering logic for tabs and chips
  List<CertificateModel> _getFilteredList(CertStatus status) {
    return _allCertificates.where((cert) {
      final matchesStatus = cert.status == status;
      final matchesCategory = _selectedCategory == CertCategory.all ||
          cert.category == _selectedCategory;
      return matchesStatus && matchesCategory;
    }).toList();
  }

  String _getCategoryTitle(CertCategory category) {
    switch (category) {
      case CertCategory.all:
        return context.tr('cat_all');
      case CertCategory.experience:
        return context.tr('cat_exp');
      case CertCategory.skills:
        return context.tr('cat_skills');
      case CertCategory.academic:
        return context.tr('cat_academic');
      case CertCategory.volunteering:
        return context.tr('cat_vol');
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDarkTheme ? Colors.white24 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: context.appBg,
      body: Column(
        children: [
          Container(
            color: context.cardBg,
            child: TabBar(
              controller: _tabController,
              labelColor: brandColor,
              unselectedLabelColor: context.subText,
              indicatorColor: brandColor,
              indicatorWeight: 3,
              tabs: [
                Tab(
                  icon: const Icon(Icons.verified_rounded, size: 20),
                  text: context.tr('cert_tab_earned'),
                ),
                Tab(
                  icon: const Icon(Icons.pending_actions_rounded, size: 20),
                  text: context.tr('cert_tab_pending'),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: context.cardBg,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: CertCategory.values.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(
                        _getCategoryTitle(cat),
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white : context.mainText,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: brandColor,
                      backgroundColor: context.softBg,
                      showCheckmark: false,
                      side: BorderSide(
                        color: isSelected ? brandColor : borderColor,
                      ),
                      onSelected: (val) {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCertListView(CertStatus.earned),
                _buildCertListView(CertStatus.pending),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Building the list for each tab
  Widget _buildCertListView(CertStatus status) {
    final list = _getFilteredList(status);

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              status == CertStatus.earned
                  ? Icons.workspace_premium_outlined
                  : Icons.pending_outlined,
              size: 50,
              color: context.subText,
            ),
            const SizedBox(height: 10),
            Text(
              status == CertStatus.earned
                  ? context.tr('empty_earned')
                  : context.tr('empty_pending'),
              style: TextStyle(color: context.subText, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        return _buildCertificateCard(item);
      },
    );
  }

  // The card widget for each certificate
  Widget _buildCertificateCard(CertificateModel item) {
    final isEarned = item.status == CertStatus.earned;

    IconData getLeadingIcon() {
      switch (item.category) {
        case CertCategory.experience:
          return Icons.business_center_rounded;
        case CertCategory.skills:
          return Icons.lightbulb_rounded;
        case CertCategory.academic:
          return Icons.school_rounded;
        case CertCategory.volunteering:
          return Icons.volunteer_activism_rounded;
        case CertCategory.all:
          return Icons.card_membership_rounded;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: context.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isEarned
              ? (item.isInternalApp
                  ? brandColor.withValues(alpha: 0.12)
                  : Colors.blueGrey.withValues(alpha: 0.15))
              : Colors.orange.withValues(alpha: 0.15),
          radius: 24,
          child: Icon(
            getLeadingIcon(),
            color: isEarned
                ? (item.isInternalApp ? brandColor : Colors.blueGrey)
                : Colors.orange.shade800,
            size: 24,
          ),
        ),
        title: Text(
          context.td(item.title),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: context.mainText,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.td(item.organization)} • ${context.td(item.issueDate)}',
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isEarned
                          ? Colors.green.withValues(alpha: 0.15)
                          : Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isEarned
                          ? context.tr('verified_cred')
                          : context.tr('pending_ver'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isEarned
                            ? Colors.green.shade600
                            : Colors.orange.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.softBg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.isInternalApp
                          ? context.tr('in_app')
                          : context.tr('external_org'),
                      style: TextStyle(fontSize: 10, color: context.subText),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded,
            size: 16, color: context.subText),
        onTap: () {
          if (isEarned) {
            _showFormalCertificateModal(item);
          } else {
            _showPendingDetailsModal(item);
          }
        },
      ),
    );
  }

  Widget _infoRow(BuildContext ctx, String label, String value,
      {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: ctx.subText)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: valueColor ?? ctx.mainText,
            ),
          ),
        ),
      ],
    );
  }

  // Modal for pending certificates
  void _showPendingDetailsModal(CertificateModel item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.hourglass_bottom_rounded,
                    color: Colors.orange.shade800, size: 28),
                const SizedBox(width: 10),
                Text(
                  ctx.tr('review_title'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: ctx.mainText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ctx.trf('review_body', {
                't': ctx.td(item.title),
                'o': ctx.td(item.organization),
              }),
              style: TextStyle(fontSize: 13, color: ctx.subText, height: 1.3),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ctx.softBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _infoRow(ctx, ctx.tr('submission_id'), item.credentialId),
                  const SizedBox(height: 8),
                  _infoRow(ctx, ctx.tr('role_context'), ctx.td(item.roleOrContext)),
                  const SizedBox(height: 8),
                  _infoRow(ctx, ctx.tr('expected_review'), ctx.tr('hours_24_48'),
                      valueColor: Colors.orange),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(ctx.tr('close')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Modal to show the full certificate design.
  // The certificate itself stays white like a paper document in both themes.
  void _showFormalCertificateModal(CertificateModel item) {
    final studentName =
        FirebaseAuth.instance.currentUser?.displayName ??
            context.tr('student_word');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.subText,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade400, width: 2),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Icon(Icons.verified_outlined,
                            color: brandColor, size: 28),
                        Text(
                          item.category == CertCategory.experience
                              ? ctx.tr('cert_of_exp')
                              : ctx.tr('official_cred'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            color: Colors.black87,
                          ),
                        ),
                        const Icon(Icons.workspace_premium,
                            color: Colors.amber, size: 28),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(ctx.tr('certifies'),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 6),
                    Text(
                      studentName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: brandColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ctx.tr('completed')}\n"${ctx.td(item.title)}"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, height: 1.35, color: Colors.black87),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ctx.trf('role_is', {'r': ctx.td(item.roleOrContext)}),
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ctx.trf('issuer_line', {
                        'o': ctx.td(item.organization),
                        'd': ctx.td(item.issueDate),
                      }),
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.amber.shade700, width: 2),
                              ),
                              child: Icon(Icons.verified_user,
                                  color: Colors.amber.shade700, size: 28),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ctx.tr('official_seal'),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade800,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: Colors.grey.shade400),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.qr_code_2_rounded,
                                  size: 38, color: Colors.black87),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.credentialId,
                              style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: Text(ctx.tr('share')),
                      onPressed: () {
                        final messenger = ScaffoldMessenger.of(context);
                        final text = ctx.tr('share_soon');
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(content: Text(text)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(ctx.tr('download_pdf')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        final messenger = ScaffoldMessenger.of(context);
                        final text = ctx.tr('pdf_soon');
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(content: Text(text)),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}