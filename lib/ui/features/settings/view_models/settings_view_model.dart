import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsViewModel extends ChangeNotifier {
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyOled = 'is_oled';
  static const String _keyBrightnessMax = 'is_brightness_max';
  static const String _keyWakelock = 'is_wakelock';
  static const String _keyLockScreenShow = 'is_lock_screen_show';
  static const String _keyLanguage = 'language_code';

  final SharedPreferences _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  bool _isOledTheme = false;
  bool _isBrightnessMaximized = true;
  bool _isWakelockEnabled = true;
  bool _isLockScreenShowEnabled = false;
  String? _languageCode;

  SettingsViewModel(this._prefs) {
    _loadSettings();
  }

  ThemeMode get themeMode => _themeMode;
  bool get isOledTheme => _isOledTheme;
  bool get isBrightnessMaximized => _isBrightnessMaximized;
  bool get isWakelockEnabled => _isWakelockEnabled;
  bool get isLockScreenShowEnabled => _isLockScreenShowEnabled;
  String? get languageCode => _languageCode;

  void _loadSettings() {
    final themeStr = _prefs.getString(_keyThemeMode);
    if (themeStr == 'light') {
      _themeMode = ThemeMode.light;
    } else if (themeStr == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.system;
    }

    _isOledTheme = _prefs.getBool(_keyOled) ?? false;
    _isBrightnessMaximized = _prefs.getBool(_keyBrightnessMax) ?? true;
    _isWakelockEnabled = _prefs.getBool(_keyWakelock) ?? true;
    _isLockScreenShowEnabled = _prefs.getBool(_keyLockScreenShow) ?? false;
    _languageCode = _prefs.getString(_keyLanguage);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    String modeStr = 'system';
    if (mode == ThemeMode.light) modeStr = 'light';
    if (mode == ThemeMode.dark) modeStr = 'dark';
    await _prefs.setString(_keyThemeMode, modeStr);
    notifyListeners();
  }

  Future<void> setOledTheme(bool enabled) async {
    _isOledTheme = enabled;
    await _prefs.setBool(_keyOled, enabled);
    notifyListeners();
  }

  Future<void> setBrightnessMaximized(bool enabled) async {
    _isBrightnessMaximized = enabled;
    await _prefs.setBool(_keyBrightnessMax, enabled);
    notifyListeners();
  }

  Future<void> setWakelockEnabled(bool enabled) async {
    _isWakelockEnabled = enabled;
    await _prefs.setBool(_keyWakelock, enabled);
    notifyListeners();
  }

  Future<void> setLockScreenShowEnabled(bool enabled) async {
    _isLockScreenShowEnabled = enabled;
    await _prefs.setBool(_keyLockScreenShow, enabled);
    notifyListeners();
  }

  Future<void> setLanguageCode(String? code) async {
    _languageCode = code;
    if (code == null) {
      await _prefs.remove(_keyLanguage);
    } else {
      await _prefs.setString(_keyLanguage, code);
    }
    notifyListeners();
  }
}
