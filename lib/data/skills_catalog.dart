import 'package:flutter/material.dart';

class SkillCategory {
  final String name;
  final IconData icon;
  final List<String> skills;

  const SkillCategory(this.name, this.icon, this.skills);
}

// Skills for every field, not only programming
const List<SkillCategory> kSkillCategories = [
  SkillCategory('Programming & Tech', Icons.code, [
    'Flutter & Dart',
    'Python',
    'Java',
    'JavaScript',
    'SQL & Databases',
    'Web Development',
    'Backend & APIs',
    'Git & GitHub',
    'Cyber Security',
    'Machine Learning',
    'Data Analysis',
    'UI/UX Design',
    'Cloud Computing',
    'Networking',
  ]),
  SkillCategory('Engineering & Design', Icons.engineering_outlined, [
    'AutoCAD',
    'SolidWorks',
    'Revit & BIM',
    '3D Modeling',
    'Technical Drawing',
    'Circuit Design',
    'Arduino & Electronics',
    'Structural Analysis',
    'Project Planning',
    'Quality Control',
  ]),
  SkillCategory('Business & Finance', Icons.business_center_outlined, [
    'Excel & Spreadsheets',
    'Accounting Basics',
    'Financial Analysis',
    'Marketing Strategy',
    'Social Media Marketing',
    'Entrepreneurship',
    'Project Management',
    'Sales & Negotiation',
    'Business Writing',
    'Customer Service',
  ]),
  SkillCategory('Health & Science', Icons.health_and_safety_outlined, [
    'First Aid',
    'Anatomy Basics',
    'Pharmacology Basics',
    'Nutrition Planning',
    'Research Methods',
    'Lab Techniques',
    'Patient Communication',
    'Medical Terminology',
    'Statistics (SPSS)',
    'Public Health',
  ]),
  SkillCategory('Law & Social Sciences', Icons.gavel_outlined, [
    'Legal Writing',
    'Contract Basics',
    'Debate',
    'Psychology Basics',
    'Counseling Skills',
    'Research Writing',
    'Critical Thinking',
    'Case Analysis',
    'Human Rights Basics',
    'Teaching Methods',
  ]),
  SkillCategory('Creative & Media', Icons.palette_outlined, [
    'Graphic Design',
    'Photoshop & Illustrator',
    'Video Editing',
    'Photography',
    'Content Writing',
    'Storytelling',
    'Fashion Sketching',
    'Interior Styling',
    'Podcasting',
    'Brand Identity',
  ]),
  SkillCategory('Languages & Communication', Icons.translate, [
    'English Conversation',
    'Academic Writing',
    'IELTS Preparation',
    'Turkish Language',
    'Arabic Language',
    'Presentation Skills',
    'Translation',
    'Public Speaking',
    'Report Writing',
    'Note-taking',
  ]),
  SkillCategory('Career & Life Skills', Icons.work_outline, [
    'Time Management',
    'Leadership',
    'Teamwork',
    'CV Writing',
    'Interview Skills',
    'Study Techniques',
    'LinkedIn Profile',
    'Networking Skills',
    'Stress Management',
    'Financial Literacy',
  ]),
  SkillCategory('Talents & Hobbies', Icons.emoji_events_outlined, [
    'Drawing',
    'Singing',
    'Playing Guitar',
    'Playing Piano',
    'Chess',
    'Cooking',
    'Calligraphy',
    'Fitness Training',
    'Football',
    'Swimming',
    'Handicrafts',
  ]),
];

// These two are shown to everyone, whatever the major is
const List<String> kGeneralCategoryNames = [
  'Career & Life Skills',
  'Talents & Hobbies',
];

// Which skill categories belong to each major
const Map<String, List<String>> kMajorCategories = {
  'Software Engineering': ['Programming & Tech'],
  'Computer Engineering': ['Programming & Tech', 'Engineering & Design'],
  'Information Systems': ['Programming & Tech', 'Business & Finance'],
  'Electrical & Electronics Engineering': [
    'Engineering & Design',
    'Programming & Tech'
  ],
  'Civil Engineering': ['Engineering & Design'],
  'Industrial Engineering': ['Engineering & Design', 'Business & Finance'],
  'Architecture': ['Engineering & Design', 'Creative & Media'],
  'Interior Architecture': ['Engineering & Design', 'Creative & Media'],
  'Business Administration': ['Business & Finance'],
  'Marketing': ['Business & Finance', 'Creative & Media'],
  'Accounting & Finance': ['Business & Finance'],
  'International Trade': ['Business & Finance', 'Languages & Communication'],
  'Law': ['Law & Social Sciences', 'Languages & Communication'],
  'Psychology': ['Law & Social Sciences', 'Health & Science'],
  'Pharmacy': ['Health & Science'],
  'Nursing': ['Health & Science'],
  'Physiotherapy': ['Health & Science'],
  'Nutrition & Dietetics': ['Health & Science'],
  'Dentistry': ['Health & Science'],
  'Graphic Design': ['Creative & Media'],
  'Fashion Design': ['Creative & Media'],
  'Communication & Media': ['Creative & Media', 'Languages & Communication'],
  'English Language & Literature': ['Languages & Communication'],
  'Education': ['Languages & Communication', 'Law & Social Sciences'],
};

List<SkillCategory> categoriesForMajor(String? major) {
  final names = kMajorCategories[major] ?? const <String>[];
  return kSkillCategories.where((c) => names.contains(c.name)).toList();
}

// Every skill once, sorted A-Z (used by the search box)
List<String> get kAllSkills {
  final set = <String>{};
  for (final c in kSkillCategories) {
    set.addAll(c.skills);
  }
  return set.toList()..sort();
}