import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/app_strings.dart';
import '../services/certificate_pdf.dart';
import '../theme/colors.dart';
import 'add_certificate_screen.dart';
import 'verify_certificate_screen.dart';

// Address that the QR code opens (the real page comes with Firebase Hosting)
const String kVerifyUrl = 'https://jisr-app-c6fb7.web.app/verify/';

// One certificate, read from the "certificates" collection in Firestore
class Certificate {
  final String id;
  final String title;
  final String issuer;
  final String category; // skill, experience, academic, volunteering
  final String status; // verified or pending
  final String role;
  final bool isInternal; // true when the certificate came from the Jisr tests
  final int? score;
  final int? hours;
  final DateTime date;

  Certificate({
    required this.id,
    required this.title,
    required this.issuer,
    required this.category,
    required this.status,
    required this.role,
    required this.isInternal,
    required this.date,
    this.score,
    this.hours,
  });

  factory Certificate.fromMap(Map<String, dynamic> m) {
    final ts = m['date'];
    return Certificate(
      id: (m['credentialId'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      issuer: (m['issuer'] ?? '') as String,
      category: (m['category'] ?? 'skill') as String,
      status: (m['status'] ?? 'pending') as String,
      role: (m['roleOrContext'] ?? '') as String,
      isInternal: (m['isInternalApp'] ?? false) as bool,
      score: (m['score'] as num?)?.toInt(),
      hours: (m['hours'] as num?)?.toInt(),
      // a new document has no server time for a moment, so we use now
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }

  bool get isVerified => status == 'verified';
  String get dateText => '${date.day}/${date.month}/${date.year}';
}

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _category = 'all';

  // only my certificates, live from Firestore
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance
          .collection('certificates')
          .where('userId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .snapshots();

  static const _categories = ['all', 'experience', 'skill', 'academic', 'volunteering'];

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

  String _categoryName(String c) {
    switch (c) {
      case 'experience':
        return context.tr('cat_exp');
      case 'skill':
        return context.tr('cat_skills');
      case 'academic':
        return context.tr('cat_academic');
      case 'volunteering':
        return context.tr('cat_vol');
    }
    return context.tr('cat_all');
  }

  IconData _categoryIcon(String c) {
    switch (c) {
      case 'experience':
        return Icons.business_center_rounded;
      case 'skill':
        return Icons.lightbulb_rounded;
      case 'academic':
        return Icons.school_rounded;
      case 'volunteering':
        return Icons.volunteer_activism_rounded;
    }
    return Icons.card_membership_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        context.isDarkTheme ? Colors.white24 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: context.appBg,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '${context.tr('err_rules')}\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.subText),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // newest first
          final all = snap.data!.docs
              .map((d) => Certificate.fromMap(d.data()))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));

          List<Certificate> pick(bool verified) => all
              .where((c) =>
                  c.isVerified == verified &&
                  (_category == 'all' || c.category == _category))
              .toList();

          return Column(
            children: [
              // two buttons at the top: add a certificate / verify one
              Container(
                color: context.cardBg,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(context.tr('add_cert')),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AddCertificateScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: Text(context.tr('verify_cert')),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const VerifyCertificateScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                    children: _categories.map((cat) {
                      final selected = _category == cat;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          label: Text(
                            _categoryName(cat),
                            style: TextStyle(
                              fontSize: 12,
                              color: selected ? Colors.white : context.mainText,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          selected: selected,
                          selectedColor: brandColor,
                          backgroundColor: context.softBg,
                          showCheckmark: false,
                          side: BorderSide(
                              color: selected ? brandColor : borderColor),
                          onSelected: (_) => setState(() => _category = cat),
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
                    _list(pick(true), true),
                    _list(pick(false), false),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _list(List<Certificate> items, bool earned) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                earned
                    ? Icons.workspace_premium_outlined
                    : Icons.pending_outlined,
                size: 50,
                color: context.subText,
              ),
              const SizedBox(height: 10),
              Text(
                earned ? context.tr('empty_earned') : context.tr('empty_pending'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.subText, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, i) => _card(items[i]),
    );
  }

  Widget _card(Certificate c) {
    final color = c.isVerified
        ? (c.isInternal ? brandColor : Colors.blueGrey)
        : Colors.orange.shade800;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: context.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(_categoryIcon(c.category), color: color, size: 24),
        ),
        title: Text(
          context.td(c.title),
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
                '${context.td(c.issuer)} • ${c.dateText}',
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _smallTag(
                    c.isVerified
                        ? context.tr('verified_cred')
                        : context.tr('pending_ver'),
                    c.isVerified
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.orange.withValues(alpha: 0.15),
                    c.isVerified
                        ? Colors.green.shade600
                        : Colors.orange.shade700,
                  ),
                  _smallTag(
                    c.isInternal
                        ? context.tr('in_app')
                        : context.tr('external_org'),
                    context.softBg,
                    context.subText,
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded,
            size: 16, color: context.subText),
        onTap: () => c.isVerified ? _showCertificate(c) : _showPending(c),
      ),
    );
  }

  Widget _smallTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(text,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.bold, color: fg)),
    );
  }

  Widget _infoRow(BuildContext ctx, String label, String value,
      {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: ctx.subText)),
        const SizedBox(width: 12),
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

  // text under the title: role, score or volunteering hours
  String _extraLine(BuildContext ctx, Certificate c) {
    final parts = <String>[];
    if (c.role.isNotEmpty) parts.add(ctx.td(c.role));
    if (c.score != null) parts.add(ctx.trf('score_is', {'n': c.score!}));
    if (c.hours != null) parts.add(ctx.trf('hours_n', {'n': c.hours!}));
    return parts.join(' • ');
  }

  // Details of a certificate that is still waiting for review
  void _showPending(Certificate c) {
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
                Expanded(
                  child: Text(
                    ctx.tr('review_title'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: ctx.mainText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ctx.trf('review_body', {
                't': ctx.td(c.title),
                'o': ctx.td(c.issuer),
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
                  _infoRow(ctx, ctx.tr('submission_id'), c.id),
                  const SizedBox(height: 8),
                  _infoRow(ctx, ctx.tr('role_context'),
                      _extraLine(ctx, c).isEmpty ? '-' : _extraLine(ctx, c)),
                  const SizedBox(height: 8),
                  _infoRow(ctx, ctx.tr('expected_review'),
                      ctx.tr('hours_24_48'),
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

  // The full certificate. It stays white like paper in both themes.
  void _showCertificate(Certificate c) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName ?? '').isNotEmpty
        ? user!.displayName!
        : context.tr('student_word');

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
                        Flexible(
                          child: Text(
                            c.category == 'experience'
                                ? ctx.tr('cert_of_exp')
                                : ctx.tr('official_cred'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                              color: Colors.black87,
                            ),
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
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: brandColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ctx.tr('completed')}\n"${ctx.td(c.title)}"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, height: 1.35, color: Colors.black87),
                    ),
                    if (_extraLine(ctx, c).isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _extraLine(ctx, c),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      ctx.trf('issuer_line', {
                        'o': ctx.td(c.issuer),
                        'd': c.dateText,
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
                            // a real QR code with the verification link
                            QrImageView(
                              data: '$kVerifyUrl${c.id}',
                              size: 84,
                              padding: EdgeInsets.zero,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.id,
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
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(ctx.tr('copy_link')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final text = ctx.tr('link_copied');
                    await Clipboard.setData(
                        ClipboardData(text: '$kVerifyUrl${c.id}'));
                    messenger.showSnackBar(SnackBar(content: Text(text)));
                  },
                ),
              ),
              const SizedBox(height: 10),
              // downloads the certificate as a PDF file
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(ctx.tr('cert_pdf')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandColor,
                    side: const BorderSide(color: brandColor),
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final wait = ctx.tr('pdf_wait');
                    final fail = ctx.tr('pdf_fail');
                    messenger.showSnackBar(SnackBar(content: Text(wait)));
                    try {
                      await downloadCertificatePdf(
                        studentName: name,
                        title: c.title,
                        issuer: c.issuer,
                        dateText: c.dateText,
                        id: c.id,
                        url: '$kVerifyUrl${c.id}',
                        isExperience: c.category == 'experience',
                        extraLine: _pdfExtraLine(c),
                      );
                    } catch (e) {
                      debugPrint('PDF error: $e');
                      messenger.showSnackBar(SnackBar(content: Text(fail)));
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  // same as _extraLine but always in English (for the PDF)
  String _pdfExtraLine(Certificate c) {
    final parts = <String>[];
    if (c.role.isNotEmpty) parts.add(c.role);
    if (c.score != null) parts.add('Score: ${c.score}%');
    if (c.hours != null) parts.add('${c.hours} volunteering hours');
    return parts.join(' • ');
  }
}
