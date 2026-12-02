import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'certificates_screen.dart';

// The page that opens when someone scans the QR code on a certificate.
// No login is needed, anyone with the link can check the certificate.
class PublicVerifyScreen extends StatefulWidget {
  final String certId;
  const PublicVerifyScreen({super.key, required this.certId});

  @override
  State<PublicVerifyScreen> createState() => _PublicVerifyScreenState();
}

class _PublicVerifyScreenState extends State<PublicVerifyScreen> {
  late final Future<Map<String, dynamic>?> _future = _load();

  Future<Map<String, dynamic>?> _load() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('certificates')
          .doc(widget.certId.trim().toUpperCase())
          .get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  String _categoryName(String c) {
    switch (c) {
      case 'experience':
        return context.tr('cat_exp');
      case 'academic':
        return context.tr('cat_academic');
      case 'volunteering':
        return context.tr('cat_vol');
    }
    return context.tr('cat_skills');
  }

  // Green or orange bar at the top: is the certificate verified?
  Widget _statusBar(bool verified) {
    final color = verified ? Colors.green : Colors.orange.shade800;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(verified ? Icons.verified : Icons.hourglass_top,
              color: color, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              verified
                  ? context.tr('cert_valid')
                  : context.tr('cert_pending_found'),
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
  }

  // The certificate picture, without the score
  Widget _certificate(Certificate c, String name) {
    final extra = <String>[];
    if (c.role.isNotEmpty) extra.add(context.td(c.role));
    if (c.hours != null) extra.add(context.trf('hours_n', {'n': c.hours!}));

    return Container(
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
              const Icon(Icons.verified_outlined, color: brandColor, size: 28),
              Flexible(
                child: Text(
                  c.category == 'experience'
                      ? context.tr('cert_of_exp')
                      : context.tr('official_cred'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: Colors.black87,
                  ),
                ),
              ),
              const Icon(Icons.workspace_premium, color: Colors.amber, size: 28),
            ],
          ),
          const Divider(height: 24),
          Text(context.tr('certifies'),
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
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
            '${context.tr('completed')}\n"${context.td(c.title)}"',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, height: 1.35, color: Colors.black87),
          ),
          if (extra.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                extra.join(' • '),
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
            context.trf('issuer_line', {
              'o': context.td(c.issuer),
              'd': c.dateText,
            }),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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
                      border:
                          Border.all(color: Colors.amber.shade700, width: 2),
                    ),
                    child: Icon(Icons.verified_user,
                        color: Colors.amber.shade700, size: 28),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('official_seal'),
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
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: TextStyle(fontSize: 13, color: context.subText)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.mainText),
            ),
          ),
        ],
      ),
    );
  }

  // The second paper: all the details, with the score
  Widget _details(Certificate c, Map<String, dynamic> m, String name) {
    final major = (m['major'] ?? '') as String;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.isDarkTheme ? Colors.white12 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('pv_details'),
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.mainText),
          ),
          const SizedBox(height: 6),
          _row(context.tr('holder_name'), name),
          if (major.isNotEmpty) _row(context.tr('pv_major'), context.td(major)),
          _row(context.tr('pv_subject'), context.td(c.title)),
          _row(context.tr('pv_category'), _categoryName(c.category)),
          _row(context.tr('pv_issuer'), context.td(c.issuer)),
          _row(context.tr('pv_date'), c.dateText),
          if (c.score != null) _row(context.tr('pv_score'), '${c.score}%'),
          if (c.hours != null)
            _row(context.tr('pv_hours'), '${c.hours}'),
          _row(
            context.tr('pv_status'),
            c.isVerified
                ? context.tr('pv_status_ok')
                : context.tr('pv_status_wait'),
          ),
          _row(context.tr('pv_id'), c.id),
        ],
      ),
    );
  }

  Widget _notFound() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red),
      ),
      child: Column(
        children: [
          const Icon(Icons.cancel, color: Colors.red, size: 48),
          const SizedBox(height: 8),
          Text(
            context.tr('cert_not_found'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.mainText),
          ),
          const SizedBox(height: 6),
          Text(
            widget.certId,
            style: TextStyle(color: context.subText),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(
        title: Text(context.tr('verify_cert')),
        centerTitle: true,
        actions: [
          // the person who scans can choose the language
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            onSelected: LanguageController.set,
            itemBuilder: (_) => [
              for (final e in kLanguages.entries)
                PopupMenuItem(value: e.key, child: Text(e.value)),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: FutureBuilder<Map<String, dynamic>?>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final m = snap.data;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (m == null)
                    _notFound()
                  else ...[
                    _statusBar(m['status'] == 'verified'),
                    const SizedBox(height: 16),
                    _certificate(Certificate.fromMap(m),
                        (m['studentName'] ?? '') as String),
                    const SizedBox(height: 16),
                    _details(Certificate.fromMap(m), m,
                        (m['studentName'] ?? '') as String),
                  ],
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}