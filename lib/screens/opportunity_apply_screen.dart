import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';

import '../data/opportunities.dart';
import '../l10n/app_strings.dart';
import '../services/opportunity_service.dart';
import '../theme/colors.dart';

// The form the student fills before applying (name, age, phone, note, CV)
class OpportunityApplyScreen extends StatefulWidget {
  final Opportunity opp;
  const OpportunityApplyScreen({super.key, required this.opp});

  @override
  State<OpportunityApplyScreen> createState() => _OpportunityApplyScreenState();
}

class _OpportunityApplyScreenState extends State<OpportunityApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  final _service = OpportunityService();

  String? _cvName;
  Uint8List? _cvBytes;
  String? _cvError;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  // we already know the name so we write it for the student
  Future<void> _loadName() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final name = doc.data()?['fullName'];
    if (name is String && mounted) setState(() => _name.text = name);
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickCv() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > OpportunityService.maxCvBytes) {
        setState(() => _cvError = context.tr('opp_cv_big'));
        return;
      }
      setState(() {
        _cvName = file.name;
        _cvBytes = bytes;
        _cvError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cvError = context.tr('opp_read_fail'));
    }
  }

  Future<void> _submit() async {
    final ok = _formKey.currentState!.validate();
    if (_cvBytes == null) {
      setState(() => _cvError = context.tr('opp_cv_need'));
      return;
    }
    if (!ok) return;
    setState(() => _sending = true);
    try {
      if (await _service.alreadyApplied(widget.opp.id)) {
        if (!mounted) return;
        setState(() => _sending = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('opp_dup'))));
        return;
      }
      await _service.apply(
        opp: widget.opp,
        fullName: _name.text.trim(),
        age: int.parse(_age.text.trim()),
        phone: _phone.text.trim(),
        note: _note.text.trim(),
        cvName: _cvName!,
        cvBytes: _cvBytes!,
      );
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 52),
          title: Text(ctx.tr('opp_sent_title')),
          content: Text(ctx.trf('opp_sent_body', {'o': widget.opp.org})),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('ok')),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('send_failed'))));
    }
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    final o = widget.opp;
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(context.tr('opp_form_title')), centerTitle: true),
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
                    Text(context.td(o.title),
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.mainText)),
                    const SizedBox(height: 4),
                    Text('${o.org} • ${context.td(o.city)}',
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
              TextFormField(
                controller: _age,
                keyboardType: TextInputType.number,
                decoration: _dec(context.tr('opp_age'), Icons.cake_outlined),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return (n == null || n < 16 || n > 60)
                      ? context.tr('opp_age_bad')
                      : null;
                },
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
              const SizedBox(height: 14),
              TextFormField(
                controller: _note,
                maxLines: 3,
                maxLength: 300,
                decoration: _dec(context.tr('opp_note'), Icons.notes_outlined),
              ),
              const SizedBox(height: 8),
              Text(context.tr('opp_cv'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: context.mainText)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: Icon(_cvBytes == null
                    ? Icons.attach_file
                    : Icons.picture_as_pdf_outlined),
                label: Text(_cvName ?? context.tr('opp_cv_pick'),
                    overflow: TextOverflow.ellipsis),
                onPressed: _sending ? null : _pickCv,
              ),
              const SizedBox(height: 6),
              Text(_cvError ?? context.tr('opp_cv_hint'),
                  style: TextStyle(
                      fontSize: 12,
                      color: _cvError != null ? Colors.red : context.subText)),
              const SizedBox(height: 4),
              Text(context.tr('opp_privacy'),
                  style: TextStyle(fontSize: 12, color: context.subText)),
              const SizedBox(height: 20),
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
                      : Text(context.tr('opp_send'),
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
