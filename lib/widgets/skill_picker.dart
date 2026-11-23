import 'package:flutter/material.dart';
import '../data/skills_catalog.dart';
import '../theme/colors.dart';

// Opens a sheet where the student picks one skill.
// Skills are grouped: in my major / outside my major / talents.
// Returns the chosen skill, or null if the sheet is closed.
Future<String?> showSkillPicker(
  BuildContext context, {
  required String title,
  String? myMajor,
  bool allowCustom = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SkillPickerSheet(
      title: title,
      myMajor: myMajor,
      allowCustom: allowCustom,
    ),
  );
}

class _SkillPickerSheet extends StatefulWidget {
  final String title;
  final String? myMajor;
  final bool allowCustom;

  const _SkillPickerSheet({
    required this.title,
    required this.myMajor,
    required this.allowCustom,
  });

  @override
  State<_SkillPickerSheet> createState() => _SkillPickerSheetState();
}

class _SkillPickerSheetState extends State<_SkillPickerSheet> {
  final TextEditingController _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _chip(String skill) {
    return ActionChip(
      label: Text(skill, style: TextStyle(fontSize: 12, color: context.mainText)),
      backgroundColor: context.softBg,
      side: BorderSide(
        color: context.isDarkTheme ? Colors.white12 : Colors.grey.shade300,
      ),
      onPressed: () => Navigator.pop(context, skill),
    );
  }

  Widget _sectionTitle(String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
          color: color ?? context.subText,
        ),
      ),
    );
  }

  Widget _category(SkillCategory c) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(c.icon, size: 16, color: brandColor),
              const SizedBox(width: 6),
              Text(
                c.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.mainText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: c.skills.map(_chip).toList(),
          ),
        ],
      ),
    );
  }

  Widget _browse() {
    final mine = categoriesForMajor(widget.myMajor);
    final mineNames = mine.map((c) => c.name).toSet();
    final general = kSkillCategories
        .where((c) => kGeneralCategoryNames.contains(c.name))
        .toList();
    final others = kSkillCategories
        .where((c) =>
            !mineNames.contains(c.name) &&
            !kGeneralCategoryNames.contains(c.name))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (mine.isNotEmpty) ...[
          _sectionTitle('IN YOUR MAJOR', color: brandColor),
          ...mine.map(_category),
        ],
        if (others.isNotEmpty) ...[
          _sectionTitle(mine.isNotEmpty ? 'OUTSIDE YOUR MAJOR' : 'ALL FIELDS'),
          ...others.map(_category),
        ],
        _sectionTitle('TALENTS & GENERAL SKILLS'),
        ...general.map(_category),
      ],
    );
  }

  Widget _results() {
    final q = _q.trim().toLowerCase();
    final all = kAllSkills;
    final matches = all.where((s) => s.toLowerCase().contains(q)).toList();
    final exact = all.any((s) => s.toLowerCase() == q);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (widget.allowCustom && !exact)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.add_circle_outline, color: brandColor),
            title: Text(
              'Add "${_q.trim()}" as my own skill',
              style: TextStyle(color: context.mainText),
            ),
            onTap: () => Navigator.pop(context, _q.trim()),
          ),
        if (matches.isEmpty && !widget.allowCustom)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Center(
              child: Text('No skills found.',
                  style: TextStyle(color: context.subText)),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: matches.map(_chip).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.85;
    final keyboard = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.subText,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: context.mainText,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _ctrl,
                onChanged: (v) => setState(() => _q = v),
                style: TextStyle(color: context.mainText),
                decoration: InputDecoration(
                  hintText: 'Search any skill...',
                  hintStyle: TextStyle(color: context.subText),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: context.softBg,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(child: _q.trim().isEmpty ? _browse() : _results()),
          ],
        ),
      ),
    );
  }
}