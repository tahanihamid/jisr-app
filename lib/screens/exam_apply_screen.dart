import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/partner_exams.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'register_screen.dart' show kMajors;

// Step 3: the application form. No card details are ever asked.
class ExamApplyScreen extends StatefulWidget {
  final PartnerSubject subject;
  final PartnerOffice office;
  const ExamApplyScreen(
      {super.key, required this.subject, required this.office});

  @override
  State<ExamApplyScreen> createState() => _ExamApplyScreenState();
}

class _ExamApplyScreenState extends State<ExamApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _major;
  int _year = 1;
  String _payment = 'Cash';
  bool _sending = false;

  // saved value (English, goes to Firestore) -> keys of the shown texts
  static const _payments = {
    'Cash': ['pay_cash', 'pay_cash_d'],
    'Card on arrival': ['pay_card', 'pay_card_d'],
    'IBAN': ['pay_iban', 'pay_iban_d'],
  };

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // Fill the form with the data we already know
  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final d = doc.data();
    if (d == null || !mounted) return;
    setState(() {
      _name.text = (d['fullName'] ?? '') as String;
      final m = d['major'];
      if (m is String && kMajors.contains(m)) _major = m;
      final y = d['year'];
      if (y is int && y >= 1 && y <= 6) _year = y;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      await FirebaseFirestore.instance.collection('examRequests').add({
        'userId': user.uid,
        'email': user.email,
        'fullName': _name.text.trim(),
        'major': _major,
        'year': _year,
        'phone': _phone.text.trim(),
        'subject': widget.subject.title,
        'office': widget.office.name,
        'city': widget.office.city,
        'price': widget.office.price,
        'paymentMethod': _payment,
        'status': 'pending', // you change this to "approved" by hand
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      await _showSuccess();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('send_failed'))),
      );
    }
  }

  Future<void> _showSuccess() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 52),
        title: Text(ctx.tr('app_submitted')),
        content: Text(
          ctx.trf('app_body', {
                's': ctx.td(widget.subject.title),
                'o': widget.office.name,
              }) +
              (_payment == 'IBAN' ? '\n\n${ctx.tr('app_iban_note')}' : ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('ok')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    // go back to the first screen of the partner exams
    Navigator.of(context)
      ..pop()
      ..pop();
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
      appBar: AppBar(
          title: Text(context.tr('exam_application')), centerTitle: true),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: brandColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.td(widget.subject.title),
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.mainText)),
                    const SizedBox(height: 4),
                    Text(
                        '${widget.office.name} \u2022 ${context.td(widget.office.city)} \u2022 \$${widget.office.price}',
                        style: TextStyle(color: context.subText)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _name,
                decoration: _dec(context.tr('full_name'), Icons.person_outline),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? context.tr('enter_full_name')
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _major,
                isExpanded: true,
                decoration: _dec(context.tr('major'), Icons.school_outlined),
                items: kMajors
                    .map((m) => DropdownMenuItem(
                        value: m, child: Text(context.td(m))))
                    .toList(),
                onChanged: (v) => setState(() => _major = v),
                validator: (v) =>
                    v == null ? context.tr('choose_major') : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _year,
                decoration: _dec(context.tr('level'), Icons.stairs_outlined),
                items: [
                  for (var y = 1; y <= 6; y++)
                    DropdownMenuItem(value: y, child: Text(context.yearLabel(y))),
                ],
                onChanged: (v) => setState(() => _year = v ?? 1),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: _dec(context.tr('phone_number'), Icons.phone_outlined),
                validator: (v) => (v == null || v.trim().length < 7)
                    ? context.tr('valid_phone')
                    : null,
              ),
              const SizedBox(height: 20),
              Text(context.tr('payment_method'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: context.mainText)),
              const SizedBox(height: 4),
              RadioGroup<String>(
                groupValue: _payment,
                onChanged: (v) => setState(() => _payment = v ?? 'Cash'),
                child: Column(
                  children: [
                    for (final e in _payments.entries)
                      RadioListTile<String>(
                        value: e.key,
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr(e.value[0]),
                            style: TextStyle(color: context.mainText)),
                        subtitle: Text(context.tr(e.value[1]),
                            style: TextStyle(
                                fontSize: 12, color: context.subText)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(context.tr('pay_note'),
                  style: TextStyle(fontSize: 12, color: context.subText)),
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _sending ? null : _submit,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: brandColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(context.tr('submit_app'),
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}