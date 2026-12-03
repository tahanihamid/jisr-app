import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import '../widgets/skill_picker.dart';
import 'register_screen.dart' show kMajors;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // The signed-in student's document in Firestore
  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // Listens to Firestore: the screen updates by itself when data changes
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _doc.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '${context.tr('profile_load_err')}\n${snap.error}',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.subText),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snap.data!.data();
        if (data == null) {
          return Center(
            child: Text(
              context.tr('profile_missing'),
              style: TextStyle(color: context.subText),
            ),
          );
        }

        final name = (data['fullName'] ?? '') as String;
        final studentId = (data['studentId'] ?? '') as String;
        final major = (data['major'] ?? '') as String;
        final year = (data['year'] as num?)?.toInt() ?? 1;
        final canTeach = List<String>.from(data['canTeach'] ?? const []);
        final wantToLearn = List<String>.from(data['wantToLearn'] ?? const []);

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: brandColor.withValues(alpha: 0.15),
                child: Text(
                  _initials(name),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: brandColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.mainText,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                '${context.td(major)} • ${context.yearLabel(year)}',
                style: TextStyle(fontSize: 14, color: context.subText),
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text(
                context.trf('student_id_is', {'id': studentId}),
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(context.tr('edit_profile')),
                onPressed: () => _openEdit(context, name, major, year),
              ),
            ),
            const SizedBox(height: 14),
            _card(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('academic_details'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.mainText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detailRow(context, Icons.school_outlined, context.tr('major'),
                      context.td(major)),
                  const Divider(),
                  _detailRow(context, Icons.calendar_today_outlined,
                      context.tr('academic_year'), context.yearLabel(year)),
                  const Divider(),
                  _detailRow(context, Icons.badge_outlined,
                      context.tr('student_id'), studentId),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _skillsCard(
              context,
              title: context.tr('skills_teach'),
              icon: Icons.lightbulb_outline,
              field: 'canTeach',
              skills: canTeach,
              major: major,
            ),
            const SizedBox(height: 16),
            _skillsCard(
              context,
              title: context.tr('skills_learn'),
              icon: Icons.menu_book_outlined,
              field: 'wantToLearn',
              skills: wantToLearn,
              major: major,
            ),
            const SizedBox(height: 16),
            _ContactCard(doc: _doc, data: data),
          ],
        );
      },
    );
  }

  // White card in light mode, dark card in dark mode
  Widget _card(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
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
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _detailRow(
      BuildContext context, IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.subText),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(fontSize: 11, color: context.subText)),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: context.mainText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _skillsCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String field,
    required List<String> skills,
    required String major,
  }) {
    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: brandColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: context.mainText,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.tr('add_skill'),
                icon: const Icon(Icons.add_circle_outline, color: brandColor),
                onPressed: () => _addSkill(context, field, title, skills, major),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (skills.isEmpty)
            Text(
              context.tr('nothing_tap'),
              style: TextStyle(color: context.subText, fontSize: 13),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: skills
                  .map(
                    (s) => InputChip(
                      label: Text(context.td(s),
                          style: const TextStyle(fontSize: 12)),
                      onDeleted: () =>
                          _doc.update({field: FieldValue.arrayRemove([s])}),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _addSkill(BuildContext context, String field, String title,
      List<String> existing, String major) async {
    // Same skills list used in the Peers screen, so matching works
    final skill = await showSkillPicker(
      context,
      title: title,
      myMajor: major,
      allowCustom: true,
    );

    final value = skill?.trim() ?? '';
    if (value.isEmpty) return;
    if (existing.any((s) => s.toLowerCase() == value.toLowerCase())) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
            SnackBar(content: Text(context.tr('skill_exists'))));
      }
      return;
    }
    await _doc.update({
      field: FieldValue.arrayUnion([value]),
    });
  }

  void _openEdit(BuildContext context, String name, String major, int year) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditProfileSheet(
        doc: _doc,
        name: name,
        major: major,
        year: year,
      ),
    );
  }
}

// Bottom sheet to edit name, major and year.
// The student ID is not editable because it is the login ID.
class _EditProfileSheet extends StatefulWidget {
  final DocumentReference<Map<String, dynamic>> doc;
  final String name;
  final String major;
  final int year;

  const _EditProfileSheet({
    required this.doc,
    required this.name,
    required this.major,
    required this.year,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.name);
  late String _major = widget.major;
  late int _year = widget.year;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('enter_full_name'))),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.doc.update({
        'fullName': _nameCtrl.text.trim(),
        'major': _major,
        'year': _year,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('save_failed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final majors = kMajors.contains(_major) ? kMajors : [_major, ...kMajors];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('edit_profile'),
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: context.tr('full_name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _major,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.tr('major'),
                border: const OutlineInputBorder(),
              ),
              items: majors
                  .map((m) => DropdownMenuItem(
                      value: m, child: Text(context.td(m))))
                  .toList(),
              onChanged: (v) => setState(() => _major = v ?? _major),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _year,
              decoration: InputDecoration(
                labelText: context.tr('academic_year'),
                border: const OutlineInputBorder(),
              ),
              items: List.generate(
                6,
                (i) => DropdownMenuItem(
                    value: i + 1, child: Text(context.yearLabel(i + 1))),
              ),
              onChanged: (v) => setState(() => _year = v ?? _year),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(backgroundColor: brandColor),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(context.tr('save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Contact info: the phone number is saved in a private place that only the
// owner can read. Email and phone are shown to other students only when the
// switch is on. Other students can always contact me through the app.
class _ContactCard extends StatelessWidget {
  final DocumentReference<Map<String, dynamic>> doc;
  final Map<String, dynamic> data;
  const _ContactCard({required this.doc, required this.data});

  DocumentReference<Map<String, dynamic>> get _private =>
      doc.collection('private').doc('contact');

  void _say(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _toggleEmail(BuildContext context, bool on) async {
    final email = FirebaseAuth.instance.currentUser?.email;
    try {
      await doc.update({
        'showEmail': on,
        // the email is copied to the public profile only when the switch is on
        'publicEmail': (on && email != null) ? email : FieldValue.delete(),
      });
    } catch (e) {
      if (context.mounted) _say(context, context.tr('save_failed'));
    }
  }

  Future<void> _togglePhone(BuildContext context, bool on, String phone) async {
    if (on && phone.isEmpty) {
      _say(context, context.tr('phone_first'));
      return;
    }
    try {
      await doc.update({
        'showPhone': on,
        'publicPhone': on ? phone : FieldValue.delete(),
      });
    } catch (e) {
      if (context.mounted) _say(context, context.tr('save_failed'));
    }
  }

  Future<void> _editPhone(
      BuildContext context, String current, bool showing) async {
    final ctrl = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('phone_label')),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '+90 5xx xxx xx xx',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('stay_cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(ctx.tr('save'))),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null) return;
    try {
      await _private.set({'phone': result}, SetOptions(merge: true));
      // keep the public copy in step if the switch is on
      if (showing) {
        await doc.update({
          'publicPhone': result.isEmpty ? FieldValue.delete() : result,
          if (result.isEmpty) 'showPhone': false,
        });
      }
      if (context.mounted) _say(context, context.tr('phone_saved'));
    } catch (e) {
      if (context.mounted) _say(context, context.tr('save_failed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final showEmail = (data['showEmail'] ?? false) as bool;
    final showPhone = (data['showPhone'] ?? false) as bool;
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: context.isDarkTheme ? Border.all(color: Colors.white12) : null,
        boxShadow: context.isDarkTheme
            ? null
            : const [
                BoxShadow(
                    color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
              ],
      ),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _private.snapshots(),
        builder: (context, snap) {
          final phone = (snap.data?.data()?['phone'] ?? '') as String;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.contact_phone_outlined,
                    color: brandColor, size: 20),
                const SizedBox(width: 8),
                Text(context.tr('contact_info'),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: context.mainText)),
              ]),
              const SizedBox(height: 8),
              Text(context.tr('contact_note'),
                  style: TextStyle(
                      fontSize: 12, height: 1.4, color: context.subText)),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: brandColor,
                title: Text(context.tr('show_email'),
                    style: TextStyle(fontSize: 14, color: context.mainText)),
                subtitle: Text(email,
                    style: TextStyle(fontSize: 12, color: context.subText)),
                value: showEmail,
                onChanged: (v) => _toggleEmail(context, v),
              ),
              const Divider(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('phone_label'),
                    style: TextStyle(fontSize: 14, color: context.mainText)),
                subtitle: Text(
                    phone.isEmpty ? context.tr('phone_not_set') : phone,
                    style: TextStyle(fontSize: 12, color: context.subText)),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined, color: brandColor),
                  onPressed: () => _editPhone(context, phone, showPhone),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: brandColor,
                title: Text(context.tr('show_phone'),
                    style: TextStyle(fontSize: 14, color: context.mainText)),
                value: showPhone,
                onChanged: (v) => _togglePhone(context, v, phone),
              ),
            ],
          );
        },
      ),
    );
  }
}