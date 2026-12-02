import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/colors.dart';

// The student sends a certificate from outside the app (work, university,
// volunteering...). It is saved as "pending" until it is checked.
class AddCertificateScreen extends StatefulWidget {
  const AddCertificateScreen({super.key});

  @override
  State<AddCertificateScreen> createState() => _AddCertificateScreenState();
}

class _AddCertificateScreenState extends State<AddCertificateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _issuer = TextEditingController();
  final _role = TextEditingController();
  final _hours = TextEditingController();

  String _category = 'experience';
  DateTime _date = DateTime.now();
  bool _sending = false;

  // saved value -> key of the shown text
  static const _categories = {
    'experience': 'cat_exp',
    'skill': 'cat_skills',
    'academic': 'cat_academic',
    'volunteering': 'cat_vol',
  };

  @override
  void dispose() {
    _title.dispose();
    _issuer.dispose();
    _role.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final db = FirebaseFirestore.instance;
      final profile = await db.collection('users').doc(user.uid).get();
      final id = 'JISR-EXT-${10000 + Random().nextInt(90000)}';

      await db.collection('certificates').doc(id).set({
        'credentialId': id,
        'userId': user.uid,
        'studentName': (profile.data()?['fullName'] ?? '') as String,
        'major': (profile.data()?['major'] ?? '') as String,
        'title': _title.text.trim(),
        'issuer': _issuer.text.trim(),
        'roleOrContext': _role.text.trim(),
        'category': _category,
        'status': 'pending', // changed to "verified" after the review
        'isInternalApp': false,
        'date': Timestamp.fromDate(_date),
        if (_category == 'volunteering')
          'hours': int.tryParse(_hours.text.trim()) ?? 0,
      });
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 52),
          title: Text(ctx.tr('cert_submitted')),
          content: Text(ctx.tr('cert_req_note')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('ok')),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('send_failed'))),
      );
    }
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.tr('add_cert')), centerTitle: true),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(context.tr('add_cert_sub'),
                  style: TextStyle(color: context.subText, height: 1.3)),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: _dec(context.tr('cert_category'), Icons.category_outlined),
                items: _categories.entries
                    .map((e) => DropdownMenuItem(
                        value: e.key, child: Text(context.tr(e.value))))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                decoration: _dec(context.tr('cert_title_f'), Icons.title),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? context.tr('enter_title')
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _issuer,
                decoration: _dec(context.tr('cert_issuer_f'), Icons.apartment),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? context.tr('enter_issuer')
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _role,
                decoration: _dec(context.tr('cert_role_f'), Icons.work_outline),
              ),
              if (_category == 'volunteering') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _hours,
                  keyboardType: TextInputType.number,
                  decoration: _dec(context.tr('cert_hours_f'), Icons.schedule),
                  validator: (v) => int.tryParse((v ?? '').trim()) == null
                      ? context.tr('enter_hours')
                      : null,
                ),
              ],
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: _dec(context.tr('cert_date_f'), Icons.event),
                  child: Text('${_date.day}/${_date.month}/${_date.year}',
                      style: TextStyle(color: context.mainText)),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _sending ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(context.tr('submit_review'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}