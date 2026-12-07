// The opportunities list. All the organizations are made up (just for the demo).
// kind is internship or volunteering. empty majors means for all majors.
class Opportunity {
  final String id;
  final String kind;
  final String title;
  final String org;
  final String city;
  final String details;
  final List<String> majors;
  const Opportunity(this.id, this.kind, this.title, this.org, this.city, this.details, this.majors);
  bool get isVolunteering => kind == 'volunteering';
}

const List<Opportunity> kOpportunities = [
  Opportunity('i_health1', 'internship', 'Nursing Assistant Intern', 'Al Noor Clinic', 'Istanbul',
      'Help the nurses with patient care, records and daily routines.',
      ['Nursing', 'Pharmacy', 'Physiotherapy', 'Nutrition & Dietetics', 'Dentistry']),
  Opportunity('i_health2', 'internship', 'Hospital Summer Trainee', 'City Care Hospital', 'Istanbul',
      'Rotate between departments and see how a hospital works.',
      ['Nursing', 'Pharmacy', 'Physiotherapy', 'Nutrition & Dietetics', 'Dentistry']),
  Opportunity('i_tech1', 'internship', 'Junior Software Developer Intern', 'Bridge Tech Office', 'Istanbul',
      'Work with a small team on web and mobile app tasks.',
      ['Software Engineering', 'Computer Engineering', 'Information Systems']),
  Opportunity('i_tech2', 'internship', 'Cyber Security Intern', 'SafeNet Security Office', 'Ankara',
      'Help the team check systems for weak points and write simple reports.',
      ['Software Engineering', 'Computer Engineering', 'Information Systems']),
  Opportunity('i_eng1', 'internship', 'Site Engineering Intern', 'Horizon Engineering Office', 'Izmir',
      'Follow engineers on projects, drawings and site visits.',
      ['Electrical & Electronics Engineering', 'Civil Engineering', 'Industrial Engineering']),
  Opportunity('i_bus1', 'internship', 'Office Administration Intern', 'Horizon Business Office', 'Istanbul',
      'Help with files, emails, meetings and daily office work.',
      ['Business Administration', 'Marketing', 'Accounting & Finance', 'International Trade']),
  Opportunity('i_bus2', 'internship', 'Marketing Assistant Intern', 'Pixel & Co. Agency', 'Online',
      'Help prepare social media posts and simple campaign reports.',
      ['Marketing', 'Business Administration', 'Communication & Media']),
  Opportunity('i_law1', 'internship', 'Law Office Trainee', 'Justice Law Office', 'Istanbul',
      'Learn how cases are prepared: files, research and court visits.',
      ['Law']),
  Opportunity('i_des1', 'internship', 'Design Studio Intern', 'Nova Design Studio', 'Istanbul',
      'Support the designers with sketches, drafts and presentations.',
      ['Architecture', 'Interior Architecture', 'Graphic Design', 'Fashion Design']),
  Opportunity('i_psy1', 'internship', 'Counseling Center Intern', 'Bright Minds Center', 'Ankara',
      'Observe sessions with the team and help with activities for children.',
      ['Psychology', 'Education']),
  Opportunity('i_med1', 'internship', 'Media Team Intern', 'City Voice Media', 'Istanbul',
      'Help write short news, shoot photos and edit simple videos.',
      ['Communication & Media', 'English Language & Literature']),
  Opportunity('v_1', 'volunteering', 'Welcome First-Year Students', 'Campus Helpers Club', 'On campus',
      'Guide new students around campus and answer their questions.',
      []),
  Opportunity('v_2', 'volunteering', 'University Events Team', 'Student Events Club', 'On campus',
      'Help organize university events, parties and open days.',
      []),
  Opportunity('v_3', 'volunteering', 'Donation Campaign Helper', 'Kind Hands Association', 'On campus',
      'Collect and sort donations for families in need.',
      []),
  Opportunity('v_4', 'volunteering', 'Help a Classmate Program', 'Peer Support Club', 'On campus',
      'Give a few hours a week to help students who need study support.',
      []),
];
