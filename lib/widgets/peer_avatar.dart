import 'package:flutter/material.dart';
import '../models/peer.dart';

// Circle with the first letter of the student's name.
// The color depends on the name, so each student keeps the same color.
class PeerAvatar extends StatelessWidget {
  final Peer peer;
  final double radius;

  const PeerAvatar({super.key, required this.peer, this.radius = 28});

  static const List<Color> _palette = [
    Color(0xFF199A9E),
    Color(0xFF3F51B5),
    Color(0xFFE64A19),
    Color(0xFF7B1FA2),
    Color(0xFF1976D2),
    Color(0xFFC2185B),
    Color(0xFF388E3C),
    Color(0xFF6D4C41),
  ];

  Color _colorFor(String name) {
    final sum = name.codeUnits.fold<int>(0, (a, b) => a + b);
    return _palette[sum % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _colorFor(peer.name),
      child: Text(
        peer.firstLetter,
        style: TextStyle(
          fontSize: radius * 0.9,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}