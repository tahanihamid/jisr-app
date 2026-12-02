import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/colors.dart';
import 'login_screen.dart';

// Change these two lines to your own details
const String kContactEmail = 'tahanihamid554@gmail.com';
const String kDeveloperName = 'Tahani Yousif Abubakr Hamid';
const String kSupervisorName = 'SİBEL BORAN';
// Arabic spelling, used only when the app language is Arabic
const String kDeveloperNameAr = 'تهاني يوسف أبوبكر حامد';
const String kSupervisorNameAr = 'سيبال بوران';
const String kAppVersion = '1.0.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Sends a password reset link to the email of the logged in student
  Future<void> _sendResetLink(BuildContext context) async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final done = context.trf('reset_sent', {'email': email});
    final auth = AuthService();

    try {
      await auth.sendResetLink(email);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(auth.friendlyError(e))));
    }
  }

  Future<void> _logOut(BuildContext context) async {
    await AuthService().signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // A white rounded box that groups one part of the settings
  // A box that is closed at first. Tap the title to open it.
  Widget _section(BuildContext context, String titleKey, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.isDarkTheme ? Colors.white12 : Colors.grey.shade300,
        ),
      ),
      // Theme removes the default lines that ExpansionTile draws
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: brandColor,
          collapsedIconColor: context.subText,
          title: Text(
            context.tr(titleKey),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.mainText,
            ),
          ),
          children: children,
        ),
      ),
    );
  }

  // A small title and a paragraph, used in the About box
  Widget _aboutBlock(BuildContext context, String titleKey, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(titleKey),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: brandColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(fontSize: 14, height: 1.45, color: context.mainText),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = languageNotifier.value == 'ar';
    return Scaffold(
      backgroundColor: context.appBg,
      appBar: AppBar(
        title: Text(
          context.tr('settings'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      // the content stays narrow on wide screens (web)
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _section(context, 'appearance', [
                SizedBox(
                  width: double.infinity,
                  child: ValueListenableBuilder<ThemeMode>(
                    valueListenable: themeNotifier,
                    builder: (context, mode, _) => SegmentedButton<ThemeMode>(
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
                ),
              ]),
              _section(context, 'language', [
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
                      onSelectionChanged: (s) => LanguageController.set(s.first),
                    ),
                  ),
                ),
              ]),
              _section(context, 'change_password', [
                Text(
                  context.trf('change_password_sub', {
                    'email': FirebaseAuth.instance.currentUser?.email ?? '',
                  }),
                  style: TextStyle(
                      fontSize: 14, height: 1.4, color: context.subText),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _sendResetLink(context),
                  icon: const Icon(Icons.lock_reset),
                  label: Text(context.tr('send_reset_link')),
                ),
              ]),
              _section(context, 'about_contact_t', [
                Text(
                  context.tr('about_contact'),
                  style: TextStyle(
                      fontSize: 14, height: 1.45, color: context.mainText),
                ),
                const SizedBox(height: 8),
                for (final k in ['contact_b1', 'contact_b2', 'contact_b3'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('•  ', style: TextStyle(color: context.mainText)),
                        Expanded(
                          child: Text(
                            context.tr(k),
                            style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: context.mainText),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  context.tr('email_label'),
                  style: TextStyle(fontSize: 12, color: context.subText),
                ),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        kContactEmail,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: brandColor,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: kContactEmail));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.tr('email_copied'))),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: Text(context.tr('copy_email')),
                    ),
                  ],
                ),
              ]),
              _section(context, 'about_jisr', [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Image.asset('assets/logo.png', height: 70),
                  ),
                ),
                _aboutBlock(context, 'about_what_t', context.tr('about_what')),
                _aboutBlock(
                  context,
                  'about_goal_t',
                  ['about_b1', 'about_b2', 'about_b3']
                      .map((k) => '•  ${context.tr(k)}')
                      .join('\n'),
                ),
                _aboutBlock(
                  context,
                  'about_idea_t',
                  context.trf('about_idea', {
                    'name': isAr ? kDeveloperNameAr : kDeveloperName,
                    'supervisor': isAr ? kSupervisorNameAr : kSupervisorName,
                  }),
                ),
              ]),
              OutlinedButton.icon(
                onPressed: () => _logOut(context),
                icon: const Icon(Icons.logout_rounded),
                label: Text(context.tr('log_out')),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '${context.tr('version')} $kAppVersion',
                  style: TextStyle(fontSize: 12, color: context.subText),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}