import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../theme/colors.dart';
import 'login_screen.dart';
import 'main_screen.dart';

const _splashDuration = Duration(seconds: 3);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_splashDuration, _goNext);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // Already signed in -> the app, otherwise -> the sign in screen
  void _goNext() {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => loggedIn ? const MainScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Same light tone as the logo image, so the edges blend in
          const ColoredBox(color: Color(0xFFF2F2F2)),
          LayoutBuilder(
            builder: (context, c) {
              // Phone (tall screen): fill the whole screen.
              // Wide screen (browser): keep the full logo visible.
              final tall = c.maxHeight >= c.maxWidth;
              return Image.asset(
                'assets/logo.png',
                fit: tall ? BoxFit.cover : BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.extension_rounded,
                        size: 80, color: brandColor),
                  );
                },
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Text(
              context.tr('tagline'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}