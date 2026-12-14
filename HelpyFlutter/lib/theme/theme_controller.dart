import 'package:flutter/material.dart';
import '../database/database_helper.dart';

/// Manages Light / Dark / System appearance persisted locally in SQLite.
class HelpyThemeController extends ChangeNotifier {
  HelpyThemeController._();

  static final HelpyThemeController instance = HelpyThemeController._();
  static const _settingKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    try {
      final raw = await DatabaseHelper.instance.getAppSetting(_settingKey);
      _mode = switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      notifyListeners();
    } catch (_) {
      // Keep ThemeMode.system if database is not initialized in tests.
    }
  }

  Future<void> setMode(ThemeMode next) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    final serialized = switch (next) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    try {
      await DatabaseHelper.instance.setAppSetting(_settingKey, serialized);
    } catch (_) {
      // Ignore persistence errors when running headless widget tests.
    }
  }

  void toggleFrom(Brightness currentBrightness) {
    final next = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    setMode(next);
  }

  @visibleForTesting
  void resetForTest([ThemeMode mode = ThemeMode.system]) {
    _mode = mode;
    notifyListeners();
  }
}
