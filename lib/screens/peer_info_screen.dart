import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/peer.dart';
import '../theme/colors.dart';
import '../widgets/peer_avatar.dart';

// Shows the details of the student I am chatting with.
// It opens when I tap their name at the top of the chat.
class PeerInfoScreen extends StatelessWidget {
  final String peerId;
  const PeerInfoScreen({super.key, required this.peerId});

  Widget _title(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: brandColor),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.mainText)),
        ],
      ),
    );
  }

  Widget _chips(BuildContext context, List<String> skills) {
    if (skills.isEmpty) {
      return Text(context.tr('nothing_yet'),
          style: TextStyle(fontSize: 13, color: context.subText));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills
          .map((s) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: brandColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(context.td(s),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: brandColor)),
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future:
            FirebaseFirestore.instance.collection('users').doc(peerId).get(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
                child: Text(context.tr('msg_failed'),
                    style: TextStyle(color: context.subText)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!.data();
          if (data == null) {
            return Center(
                child: Text(context.tr('nothing_yet'),
                    style: TextStyle(color: context.subText)));
          }
          final peer = Peer.fromUserDoc(peerId, data);
          final studentId = (data['studentId'] ?? '') as String;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: PeerAvatar(peer: peer, radius: 50)),
                const SizedBox(height: 12),
                Center(
                  child: Text(peer.name,
                      style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: context.mainText)),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                      '${context.td(peer.major)} • ${context.yearLabel(peer.year)}',
                      style: TextStyle(color: context.subText, fontSize: 14)),
                ),
                if (studentId.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.badge_outlined, color: brandColor),
                    title: Text(context.tr('student_id'),
                        style: TextStyle(fontSize: 12, color: context.subText)),
                    subtitle: SelectableText(studentId,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.mainText)),
                  ),
                ],
                if (peer.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.softBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(context.td(peer.bio),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: context.mainText)),
                  ),
                ],
                _title(context, Icons.lightbulb_outline, context.tr('can_teach')),
                _chips(context, peer.teaches),
                _title(context, Icons.menu_book_outlined,
                    context.tr('wants_learn')),
                _chips(context, peer.learns),
                if (peer.email != null)
                  ListTile(
                    contentPadding: const EdgeInsets.only(top: 14),
                    leading:
                        const Icon(Icons.email_outlined, color: brandColor),
                    title: Text(context.tr('email'),
                        style: TextStyle(fontSize: 12, color: context.subText)),
                    subtitle: SelectableText(peer.email!,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.mainText)),
                  ),
                if (peer.phone != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading:
                        const Icon(Icons.phone_outlined, color: brandColor),
                    title: Text(context.tr('phone'),
                        style: TextStyle(fontSize: 12, color: context.subText)),
                    subtitle: SelectableText(peer.phone!,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.mainText)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
