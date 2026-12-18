import 'package:flutter/material.dart';

class AppSettings {
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
  static final ValueNotifier<String> language = ValueNotifier('pl'); // 'pl' lub 'en'

  static bool get isDark => themeMode.value == ThemeMode.dark;
  static bool get isEnglish => language.value == 'en';

  static void setDarkMode(bool dark) {
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  static void setLanguage(String lang) {
    language.value = lang;
  }

  /// Prosta funkcja tłumacząca: t('Polski tekst', 'English text')
  static String t(String pl, String en) {
    return language.value == 'en' ? en : pl;
  }
}

/// Kolory dopasowane do trybu jasnego i ciemnego (w stylu J.A.K. Freeze)
class AppColors {
  static bool get _dark => AppSettings.isDark;

  static Color get bg => _dark ? const Color(0xFF1A1416) : const Color(0xFFFDF8F6);
  static Color get card => _dark ? const Color(0xFF261D20) : Colors.white;
  static Color get softCard => _dark ? const Color(0xFF332229) : const Color(0xFFFBE9EE);
  static Color get border => _dark ? const Color(0xFF3D2C32) : const Color(0xFFF2DCE2);
  static Color get primary => _dark ? const Color(0xFFD87A9A) : const Color(0xFF9E4263);
  static Color get buttonBg => const Color(0xFF9E4263);
  static Color get text => _dark ? const Color(0xFFF7ECEF) : const Color(0xFF3A262B);
  static Color get subtext => _dark ? const Color(0xFFB8A2A8) : const Color(0xFF8A7278);
  static Color get avatarBg => _dark ? const Color(0xFF4A2B36) : const Color(0xFFF3D4DE);
  static Color get inputBg => _dark ? const Color(0xFF20181B) : Colors.white;
}