import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Standart ilk girenler için default tema rengimiz (Amber)
const Color defaultPrimaryColor = Color(0xFFFFB300);

final themeColorProvider = NotifierProvider<ThemeColorNotifier, Color>(() {
  return ThemeColorNotifier();
});

class ThemeColorNotifier extends Notifier<Color> {
  static const String _colorKey = 'primary_theme_color';

  @override
  Color build() {
    _loadColor();
    return defaultPrimaryColor;
  }


  Future<void> _loadColor() async {
    final prefs = await SharedPreferences.getInstance();
    final colorValue = prefs.getInt(_colorKey);
    if (colorValue != null) {
      state = Color(colorValue);
    }
  }

  Future<void> changeColor(Color newColor) async {
    state = newColor;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_colorKey, newColor.value);
  }
}

// ARKA PLAN (Light/Dark/System) TEMA YÖNETİCİSİ
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _modeKey = 'app_theme_mode';

  @override
  ThemeMode build() {
    _loadMode();
    return ThemeMode.system;
  }

  Future<void> _loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt(_modeKey);
    if (modeIndex != null && modeIndex >= 0 && modeIndex < ThemeMode.values.length) {
      state = ThemeMode.values[modeIndex];
    }
  }

  Future<void> changeMode(ThemeMode newMode) async {
    state = newMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_modeKey, newMode.index);
  }
}
