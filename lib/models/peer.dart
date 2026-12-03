class Peer {
  final String id;
  final String name;
  final String major;
  final int year;
  final String bio;
  final List<String> teaches; // skills this student can teach
  final List<String> learns; // skills this student wants to learn
  final String? email; // only for sample profiles
  final String? phone; // only for sample profiles
  final bool isDemo;

  const Peer({
    required this.id,
    required this.name,
    required this.major,
    required this.year,
    this.bio = '',
    this.teaches = const [],
    this.learns = const [],
    this.email,
    this.phone,
    this.isDemo = false,
  });

  // First letter of the name (used in the avatar circle)
  String get firstLetter {
    final n = name.trim();
    return n.isEmpty ? '?' : n[0].toUpperCase();
  }

  // A real student who registered in the app
  factory Peer.fromUserDoc(String id, Map<String, dynamic> d) {
    return Peer(
      id: id,
      name: (d['fullName'] ?? 'Student') as String,
      major: (d['major'] ?? '') as String,
      year: (d['year'] as num?)?.toInt() ?? 1,
      bio: (d['bio'] ?? '') as String,
      teaches: List<String>.from(d['canTeach'] ?? const []),
      learns: List<String>.from(d['wantToLearn'] ?? const []),
      // only there when the student turned the switch on
      email: d['publicEmail'] as String?,
      phone: d['publicPhone'] as String?,
    );
  }
}