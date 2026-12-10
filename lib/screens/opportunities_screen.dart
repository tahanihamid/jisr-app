import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/opportunities.dart';
import '../l10n/app_strings.dart';
import '../services/opportunity_service.dart';
import '../theme/colors.dart';
import 'opportunity_apply_screen.dart';

// Shows the internships for my major and the volunteering for everyone.
// Two tabs: browse and my applications.
class OpportunitiesScreen extends StatefulWidget {
  const OpportunitiesScreen({super.key});

  @override
  State<OpportunitiesScreen> createState() => _OpportunitiesScreenState();
}

class _OpportunitiesScreenState extends State<OpportunitiesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _service = OpportunityService();
  // each tab gets its own stream, a shared one made the second tab wait forever
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _forBrowse =
      _service.myApplications();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _forMine =
      _service.myApplications();

  String _major = '';
  String _filter = 'all'; // all, internship, volunteering

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadMajor();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadMajor() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final m = doc.data()?['major'];
    if (m is String && mounted) setState(() => _major = m);
  }

  // internships only for my major, volunteering for all
  bool _shows(Opportunity o) {
    if (_filter == 'internship' && o.isVolunteering) return false;
    if (_filter == 'volunteering' && !o.isVolunteering) return false;
    if (o.isVolunteering || o.majors.isEmpty) return true;
    if (_major.isEmpty || _major == 'Other') return true;
    return o.majors.contains(_major);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: context.cardBg,
          child: TabBar(
            controller: _tabs,
            labelColor: brandColor,
            unselectedLabelColor: context.subText,
            indicatorColor: brandColor,
            tabs: [
              Tab(text: context.tr('opp_tab_browse')),
              Tab(text: context.tr('opp_tab_mine')),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [_browse(), _myApplications()],
          ),
        ),
      ],
    );
  }

  Widget _browse() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _forBrowse,
      builder: (context, snap) {
        final applied = {
          for (final d in snap.data?.docs ?? [])
            d.data()['opportunityId'] as String? ?? ''
        };
        final items = kOpportunities.where(_shows).toList();
        const filters = ['all', 'internship', 'volunteering'];
        const keys = ['opp_all', 'opp_intern', 'opp_vol'];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(context.tr(keys[i])),
                    selected: _filter == filters[i],
                    selectedColor: brandColor.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _filter = filters[i]),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(context.tr('opp_demo_note'),
                style: TextStyle(fontSize: 12, color: context.subText)),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(context.tr('opp_none'),
                      style: TextStyle(color: context.subText)),
                ),
              ),
            for (final o in items) _card(o, applied.contains(o.id)),
          ],
        );
      },
    );
  }

  Widget _card(Opportunity o, bool done) {
    final color = o.isVolunteering ? Colors.pink.shade400 : brandColor;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: context.isDarkTheme ? Colors.white12 : Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(
                  o.isVolunteering
                      ? Icons.volunteer_activism_rounded
                      : Icons.business_center_rounded,
                  color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.td(o.title),
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.mainText)),
                  Text('${o.org} • ${context.td(o.city)}',
                      style: TextStyle(fontSize: 12, color: context.subText)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text(context.td(o.details),
              style: TextStyle(fontSize: 13, color: context.mainText)),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ElevatedButton(
              onPressed: done
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => OpportunityApplyScreen(opp: o)),
                      ),
              style: ElevatedButton.styleFrom(
                  backgroundColor: brandColor, foregroundColor: Colors.white),
              child: Text(done ? context.tr('opp_applied') : context.tr('opp_apply')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _myApplications() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _forMine,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('${context.tr('err_rules')}\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.subText)),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final ta = a.data()['createdAt'] as Timestamp?;
            final tb = b.data()['createdAt'] as Timestamp?;
            if (ta == null) return -1;
            if (tb == null) return 1;
            return tb.compareTo(ta);
          });
        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.pending_actions_rounded,
                    size: 50, color: context.subText),
                const SizedBox(height: 10),
                Text(context.tr('opp_none_mine'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.subText)),
              ]),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final d in docs) _applicationTile(d.data())],
        );
      },
    );
  }

  Widget _applicationTile(Map<String, dynamic> r) {
    final approved = r['status'] == 'approved';
    final color = approved ? Colors.green : Colors.orange.shade800;
    final ts = r['createdAt'];
    final date = ts is Timestamp
        ? ts.toDate()
        : DateTime.now();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.softBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(approved ? Icons.check_circle : Icons.hourglass_top_rounded,
            color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.td('${r['title']}'),
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: context.mainText)),
              Text(
                  '${r['org']} • ${approved ? context.tr('approved') : context.tr('under_review')} • ${date.day}/${date.month}/${date.year}',
                  style: TextStyle(fontSize: 12, color: context.subText)),
            ],
          ),
        ),
      ]),
    );
  }
}
