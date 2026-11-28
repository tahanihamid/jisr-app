import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'l10n/app_strings.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await ThemeController.load(); // read the saved theme choice
  await LanguageController.load(); // read the saved language
  runApp(const JisrApp());
}

class JisrApp extends StatelessWidget {
  const JisrApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds the app whenever the student changes the theme
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: languageNotifier,
          builder: (context, lang, _) {
            return MaterialApp(
              title: 'Jisr',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              home: const SplashScreen(),
              // Arabic is written right-to-left, the others left-to-right
              builder: (context, child) => LanguageScope(
                lang: lang,
                child: Directionality(
                  textDirection:
                      lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                  child: child!,
                ),
              ),
            );
          },
        );
      },
    );
  }
}