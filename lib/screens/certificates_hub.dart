import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'certificates_screen.dart';
import 'opportunities_screen.dart';

// The certificates page in the bottom bar.
// Has a switch at the top: Certificates | Opportunities
class CertificatesHub extends StatefulWidget {
  const CertificatesHub({super.key});

  @override
  State<CertificatesHub> createState() => _CertificatesHubState();
}

class _CertificatesHubState extends State<CertificatesHub> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: context.cardBg,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                  label: Text(context.tr('opp_switch_certs'))),
              ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.work_outline, size: 18),
                  label: Text(context.tr('opp_switch_opps'))),
            ],
            selected: {_index},
            onSelectionChanged: (s) => setState(() => _index = s.first),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _index,
            children: const [CertificatesScreen(), OpportunitiesScreen()],
          ),
        ),
      ],
    );
  }
}
