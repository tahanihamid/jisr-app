import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/colors.dart';
import 'advisor_screen.dart';
import 'assessments_screen.dart';
import 'certificates_screen.dart';
import 'peers_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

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
    CertificatesScreen(),
    ProfileScreen(),
  ];

  // Settings sheet: the student chooses the theme and can log out
  void _openSettings() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('appearance'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: const Icon(Icons.light_mode_outlined),
                          label: Text(context.tr('light')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: const Icon(Icons.dark_mode_outlined),
                          label: Text(context.tr('dark')),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: const Icon(Icons.phone_iphone),
                          label: Text(context.tr('auto')),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) => ThemeController.set(s.first),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('language'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ValueListenableBuilder<String>(
                      valueListenable: languageNotifier,
                      builder: (context, lang, _) => SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          for (final e in kLanguages.entries)
                            ButtonSegment(value: e.key, label: Text(e.value)),
                        ],
                        selected: {lang},
                        onSelectionChanged: (s) =>
                            LanguageController.set(s.first),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout_rounded),
                    title: Text(context.tr('log_out')),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await AuthService().signOut();
                      if (!mounted) return;
                      Navigator.pushAndRemoveUntil(
                        this.context,
                        MaterialPageRoute(
                            builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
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