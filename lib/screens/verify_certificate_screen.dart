import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/colors.dart';

// Anyone can type a certificate ID and check if it is real
class VerifyCertificateScreen extends StatefulWidget {
  const VerifyCertificateScreen({super.key});

  @override
  State<VerifyCertificateScreen> createState() =>
      _VerifyCertificateScreenState();
}

class _VerifyCertificateScreenState extends State<VerifyCertificateScreen> {
  final _idCtrl = TextEditingController();
  bool _loading = false;
  bool _searched = false;
  Map<String, dynamic>? _found; // null = not found

  @override
  void dispose() {
    _idCtrl.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final id = _idCtrl.text.trim().toUpperCase();
    if (id.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final doc =
          await FirebaseFirestore.instance.collection('certificates').doc(id).get();
      _found = doc.data();
    } catch (e) {
      _found = null;
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _searched = true;
      });
    }
  }

  Widget _result() {
    if (!_searched) return const SizedBox.shrink();

    if (_found == null) {
      return _box(Icons.cancel, Colors.red, context.tr('cert_not_found'), '');
    }
    final c = _found!;
    final verified = c['status'] == 'verified';
    final ts = c['date'];
    final date = ts is Timestamp ? ts.toDate() : null;
    final details = '${context.tr('holder_name')}: ${c['studentName'] ?? ''}\n'
        '${context.td('${c['title']}')}\n'
        '${context.td('${c['issuer']}')}'
        '${date != null ? ' • ${date.day}/${date.month}/${date.year}' : ''}';

    return verified
        ? _box(Icons.verified, Colors.green, context.tr('cert_valid'), details)
        : _box(Icons.hourglass_top, Colors.orange.shade800,
            context.tr('cert_pending_found'), details);
  }

  Widget _box(IconData icon, Color color, String title, String text) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 44),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.mainText)),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.subText, height: 1.4)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.tr('verify_cert')), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(context.tr('verify_hint'),
              style: TextStyle(color: context.subText, height: 1.3)),
          const SizedBox(height: 16),
          TextField(
            controller: _idCtrl,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _check(),
            decoration: InputDecoration(
              labelText: context.tr('enter_cert_id'),
              hintText: 'JISR-COM-12345',
              prefixIcon: const Icon(Icons.qr_code_2),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _loading ? null : _check,
              style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(context.tr('verify_btn'),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          _result(),
        ],
      ),
    );
  }
}