import 'package:flutter/material.dart';

// One single source of truth for the theme: light / dark / system
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

const Color brandColor = Color(0xFF199A9E);
const Color brandColorLight = Color(0xFF199A9E);
const Color brandColorDark = Color(0xFF199A9E);

// true when the app is currently showing the dark theme
bool get isDarkNow {
  final mode = themeNotifier.value;
  if (mode == ThemeMode.system) {
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }
  return mode == ThemeMode.dark;
}

Color get activeBrandColor => brandColor;

Color get backgroundColor =>
    isDarkNow ? const Color(0xFF121212) : Colors.white;

Color get cardColor => isDarkNow ? const Color(0xFF1E1E1E) : Colors.white;

Color get textColor => isDarkNow ? Colors.white : Colors.black87;

Color get subtextColor =>
    isDarkNow ? Colors.grey.shade400 : Colors.grey.shade600;

// Theme-aware colors. Use these inside build() as context.cardBg, etc.
// They change automatically when the student switches light / dark.
extension ThemeColors on BuildContext {
  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;

  Color get appBg => isDarkTheme ? const Color(0xFF121212) : Colors.white;
  Color get cardBg => isDarkTheme ? const Color(0xFF1E1E1E) : Colors.white;
  Color get mainText => isDarkTheme ? Colors.white : Colors.black87;
  Color get subText =>
      isDarkTheme ? Colors.grey.shade400 : Colors.grey.shade600;
  Color get softBg =>
      isDarkTheme ? const Color(0xFF2A2A2A) : Colors.grey.shade100;
}