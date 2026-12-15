import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/connection_service.dart';
import '../services/demo_connections.dart';
import '../services/unread_service.dart';
import '../theme/colors.dart';
import 'advisor_screen.dart';
import 'assessments_screen.dart';
import 'certificates_hub.dart';
import 'connections_screen.dart';
import 'peers_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // number of requests waiting for my answer (live)
  late final Stream<int> _pending = ConnectionService().pendingForMe();

  @override
  void initState() {
    super.initState();
    DemoConnections.load(); // connections with the sample students
    UnreadService.instance.start(); // new messages
  }

  // keys of the page titles (translated when shown)
  final List<String> _titleKeys = const [
    'peers',
    'ai_advisor',
    'assessments',
    'certificates',
    'profile',
  ];

  final List<Widget> _pages = const [
    PeersScreen(),
    AdvisorScreen(),
    AssessmentsScreen(),
    CertificatesHub(),
    ProfileScreen(),
  ];

  // The settings page opens from the gear icon
  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(_titleKeys[_currentIndex]),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          // requests and connections, with a red number for new requests
          StreamBuilder<int>(
            stream: _pending,
            builder: (context, snap) {
              return ValueListenableBuilder<Set<String>>(
                valueListenable: UnreadService.instance.unread,
                builder: (context, unread, _) {
                  // new requests + chats with a new message
                  final n = (snap.data ?? 0) + unread.length;
                  return IconButton(
                    icon: Badge(
                      isLabelVisible: n > 0,
                      label: Text('$n'),
                      child: const Icon(Icons.people_alt_outlined),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ConnectionsScreen()),
                    ),
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      // the key changes with the language, so every page is built again
      body: KeyedSubtree(
        key: ValueKey(languageNotifier.value),
        child: IndexedStack(index: _currentIndex, children: _pages),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: brandColor,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.people_outline),
            activeIcon: const Icon(Icons.people),
            label: context.tr('peers'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.auto_awesome_outlined),
            activeIcon: const Icon(Icons.auto_awesome),
            label: context.tr('nav_advisor'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.assignment_outlined),
            activeIcon: const Icon(Icons.assignment),
            label: context.tr('nav_tests'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.workspace_premium_outlined),
            activeIcon: const Icon(Icons.workspace_premium),
            label: context.tr('certificates'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            activeIcon: const Icon(Icons.person),
            label: context.tr('profile'),
          ),
        ],
      ),
    );
  }
}
