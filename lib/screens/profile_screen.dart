import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/colors.dart';
import 'register_screen.dart' show kMajors;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // The signed-in student's document in Firestore
  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  // Quick suggestions for skills (not only programming)
  static const _suggestions = [
    'Public Speaking',
    'Excel',
    'English',
    'Project Management',
    'Data Analysis',
    'Graphic Design',
    'Marketing',
    'Academic Writing',
    'Leadership',
    'Time Management',
    'Python',
    'Accounting',
  ];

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
                'Could not load your profile.\n${snap.error}',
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
              'Profile not found. Please log out and register again.',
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
                '$major • Year $year',
                style: TextStyle(fontSize: 14, color: context.subText),
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text(
                'Student ID: $studentId',
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit profile'),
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
                    'Academic Details',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.mainText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detailRow(context, Icons.school_outlined, 'Major', major),
                  const Divider(),
                  _detailRow(context, Icons.calendar_today_outlined,
                      'Academic year', 'Year $year'),
                  const Divider(),
                  _detailRow(context, Icons.badge_outlined, 'Student ID',
                      studentId),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _skillsCard(
              context,
              title: 'Skills I Can Teach',
              icon: Icons.lightbulb_outline,
              field: 'canTeach',
              skills: canTeach,
            ),
            const SizedBox(height: 16),
            _skillsCard(
              context,
              title: 'Skills I Want to Learn',
              icon: Icons.menu_book_outlined,
              field: 'wantToLearn',
              skills: wantToLearn,
            ),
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
                tooltip: 'Add skill',
                icon: const Icon(Icons.add_circle_outline, color: brandColor),
                onPressed: () => _addSkill(context, field, title, skills),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (skills.isEmpty)
            Text(
              'Nothing added yet. Tap + to add.',
              style: TextStyle(color: context.subText, fontSize: 13),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: skills
                  .map(
                    (s) => InputChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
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
      List<String> existing) async {
    final controller = TextEditingController();
    final skill = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Type a skill'),
                onSubmitted: (v) => Navigator.pop(ctx, v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _suggestions
                    .where((s) => !existing.contains(s))
                    .map(
                      (s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        onPressed: () => Navigator.pop(ctx, s),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    final value = skill?.trim() ?? '';
    if (value.isEmpty) return;
    if (existing.any((s) => s.toLowerCase() == value.toLowerCase())) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Skill already added')));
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
        const SnackBar(content: Text('Please enter your full name')),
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
        const SnackBar(content: Text('Could not save. Please try again.')),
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
            const Text(
              'Edit profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _major,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Major',
                border: OutlineInputBorder(),
              ),
              items: majors
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _major = v ?? _major),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _year,
              decoration: const InputDecoration(
                labelText: 'Academic year',
                border: OutlineInputBorder(),
              ),
              items: List.generate(
                6,
                (i) => DropdownMenuItem(
                    value: i + 1, child: Text('Year ${i + 1}')),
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
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}