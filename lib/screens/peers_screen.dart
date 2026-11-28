import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/demo_peers.dart';
import '../l10n/app_strings.dart';
import '../models/peer.dart';
import '../theme/colors.dart';
import '../widgets/peer_avatar.dart';
import '../widgets/skill_picker.dart';

class PeersScreen extends StatefulWidget {
  const PeersScreen({super.key});

  @override
  State<PeersScreen> createState() => _PeersScreenState();
}

class _PeersScreenState extends State<PeersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _skillFilter; // the skill I want to learn

  // Real students who registered in the app (live from Firestore)
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream =
      FirebaseFirestore.instance.collection('users').snapshots();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(Peer p) {
    final q = _query.trim().toLowerCase();
    final f = _skillFilter?.toLowerCase();
    final skillOk = f == null || p.teaches.any((s) => s.toLowerCase() == f);
    // the search works with the English name and with the translated name
    final queryOk = q.isEmpty ||
        p.name.toLowerCase().contains(q) ||
        p.major.toLowerCase().contains(q) ||
        tdNow(p.major).toLowerCase().contains(q) ||
        p.teaches.any((s) =>
            s.toLowerCase().contains(q) || tdNow(s).toLowerCase().contains(q));
    return skillOk && queryOk;
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: context.appBg,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _usersStream,
        builder: (context, snap) {
          // Split the documents: my own profile vs. other real students
          Map<String, dynamic>? me;
          final real = <Peer>[];
          for (final d in snap.data?.docs ?? const []) {
            if (d.id == uid) {
              me = d.data();
            } else if (((d.data()['fullName'] ?? '') as String).isNotEmpty) {
              real.add(Peer.fromUserDoc(d.id, d.data()));
            }
          }
          final myMajor = me?['major'] as String?;
          final myGoals = List<String>.from(me?['wantToLearn'] ?? const []);

          // Real students first, then sample students.
          // Same major first inside each group.
          int score(Peer p) =>
              (p.isDemo ? 2 : 0) + (p.major == myMajor ? 0 : 1);
          final peers = [...real, ...kDemoPeers].where(_matches).toList()
            ..sort((a, b) => score(a).compareTo(score(b)));

          return Column(
            children: [
              _header(context, myMajor, myGoals),
              Expanded(
                child: peers.isEmpty
                    ? Center(
                        child: Text(
                          context.tr('no_students'),
                          style: TextStyle(color: context.subText),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: peers.length,
                        itemBuilder: (context, i) {
                          final p = peers[i];
                          final same = p.major == myMajor;
                          return _PeerCard(
                            peer: p,
                            filter: _skillFilter,
                            sameMajor: same,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PeerDetailScreen(
                                  peer: p,
                                  sameMajor: same,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(
    BuildContext context,
    String? myMajor,
    List<String> myGoals,
  ) {
    final borderColor =
        context.isDarkTheme ? Colors.white24 : Colors.grey.shade300;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search by name, major or skill
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: context.mainText),
            decoration: InputDecoration(
              hintText: context.tr('search_hint'),
              hintStyle: TextStyle(color: context.subText),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: context.softBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // "I want to learn" button: opens the skills list
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.school_outlined, size: 20),
                  label: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _skillFilter != null
                          ? context.td(_skillFilter!)
                          : context.tr('want_learn'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _skillFilter == null
                            ? context.subText
                            : context.mainText,
                        fontWeight: _skillFilter == null
                            ? FontWeight.normal
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    foregroundColor: brandColor,
                    side: BorderSide(
                      color: _skillFilter == null ? borderColor : brandColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    final s = await showSkillPicker(
                      context,
                      title: context.tr('learn_title'),
                      myMajor: myMajor,
                    );
                    if (!mounted) return;
                    if (s != null) setState(() => _skillFilter = s);
                  },
                ),
              ),
              if (_skillFilter != null)
                IconButton(
                  tooltip: context.tr('clear'),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _skillFilter = null),
                ),
            ],
          ),
          // Shortcuts: the skills I saved in my profile as goals
          if (myGoals.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        context.tr('my_goals'),
                        style:
                            TextStyle(fontSize: 12, color: context.subText),
                      ),
                    ),
                  ),
                  ...myGoals.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(context.td(g),
            style: const TextStyle(fontSize: 12)),
                        onPressed: () => setState(() => _skillFilter = g),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_skillFilter != null) ...[
            const SizedBox(height: 10),
            Text(
              context.trf('who_teach', {'s': context.td(_skillFilter!)}),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.subText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeerCard extends StatelessWidget {
  final Peer peer;
  final String? filter;
  final bool sameMajor;
  final VoidCallback onTap;

  const _PeerCard({
    required this.peer,
    required this.filter,
    required this.sameMajor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final f = filter?.toLowerCase();

    // Put the skill I searched for first
    final teaches = [...peer.teaches];
    if (f != null) {
      teaches.sort((a, b) {
        final ma = a.toLowerCase() == f ? 0 : 1;
        final mb = b.toLowerCase() == f ? 0 : 1;
        return ma.compareTo(mb);
      });
    }
    final shown = teaches.take(4).toList();
    final extra = teaches.length - shown.length;

    return Card(
      elevation: 1,
      color: context.cardBg,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PeerAvatar(peer: peer, radius: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      peer.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: context.mainText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${context.td(peer.major)} • ${context.yearLabel(peer.year)}',
                      style: TextStyle(color: context.subText, fontSize: 12),
                    ),
                    if (sameMajor) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.tr('same_major'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: brandColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...shown.map((s) => _skillChip(
                              context,
                              s,
                              highlight: f != null && s.toLowerCase() == f,
                            )),
                        if (extra > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '+$extra',
                              style: TextStyle(
                                  fontSize: 11, color: context.subText),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: context.subText),
            ],
          ),
        ),
      ),
    );
  }

  Widget _skillChip(BuildContext context, String skill,
      {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? brandColor : brandColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        context.td(skill),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: highlight ? Colors.white : brandColor,
        ),
      ),
    );
  }
}

class PeerDetailScreen extends StatelessWidget {
  final Peer peer;
  final bool sameMajor;

  const PeerDetailScreen({
    super.key,
    required this.peer,
    required this.sameMajor,
  });

  Widget _skillsSection(
      BuildContext context, String title, IconData icon, List<String> skills) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: brandColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.mainText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (skills.isEmpty)
            Text(context.tr('nothing_yet'),
                style: TextStyle(fontSize: 13, color: context.subText))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: skills
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: brandColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        context.td(s),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: brandColor,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(peer.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: PeerAvatar(peer: peer, radius: 50)),
            const SizedBox(height: 12),
            Center(
              child: Text(
                peer.name,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: context.mainText,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                '${context.td(peer.major)} • ${context.yearLabel(peer.year)}',
                style: TextStyle(color: context.subText, fontSize: 14),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                sameMajor ? context.tr('same_major') : context.tr('diff_major'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: sameMajor ? brandColor : context.subText,
                ),
              ),
            ),
            if (peer.bio.isNotEmpty) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.softBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.td(peer.bio),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, height: 1.4, color: context.mainText),
                ),
              ),
            ],
            _skillsSection(
                context, context.tr('can_teach'), Icons.lightbulb_outline, peer.teaches),
            _skillsSection(context, context.tr('wants_learn'),
                Icons.menu_book_outlined, peer.learns),
            if (peer.isDemo) ...[
              const SizedBox(height: 22),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.email_outlined, color: brandColor),
                title: Text(context.tr('email'),
                    style: TextStyle(fontSize: 12, color: context.subText)),
                subtitle: Text(
                  peer.email ?? '',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: context.mainText),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_outlined, color: brandColor),
                title: Text(context.tr('phone'),
                    style: TextStyle(fontSize: 12, color: context.subText)),
                subtitle: Text(
                  peer.phone ?? '',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: context.mainText),
                ),
              ),
              Text(
                context.tr('sample_profile'),
                style: TextStyle(fontSize: 11, color: context.subText),
              ),
            ],
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(peerName: peer.name),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(context.tr('message_jisr'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isMe;

  _ChatMessage({required this.text, required this.isMe});
}

class ChatScreen extends StatefulWidget {
  final String peerName;

  const ChatScreen({super.key, required this.peerName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [
    _ChatMessage(
        text: trNow('chat_hello'),
        isMe: false),
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isMe: true));
    });

    _controller.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(title: Text(widget.peerName)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Align(
                  alignment:
                      msg.isMe
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: msg.isMe ? brandColor : context.softBg,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: Radius.circular(msg.isMe ? 12 : 0),
                        bottomRight: Radius.circular(msg.isMe ? 0 : 12),
                      ),
                    ),
                    child: Text(
                      msg.text,
                      style: TextStyle(
                        color: msg.isMe ? Colors.white : context.mainText,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: context.cardBg,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: context.tr('type_message'),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: context.softBg,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: brandColor,
                    child: IconButton(
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}