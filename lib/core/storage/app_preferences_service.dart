import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists single-user local settings via [SharedPreferences].
class AppPreferencesService {
  AppPreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyProfileName = 'profile_name';
  static const String _keyProfileAvatarPath = 'profile_avatar_path';
  static const String _keyExportFolderUri = 'export_folder_uri';
  static const String _keyExportFolderLabel = 'export_folder_label';

  static const String defaultProfileName = 'My Profile';

  bool get onboardingCompleted =>
      _prefs.getBool(_keyOnboardingCompleted) ?? false;

  Future<void> setOnboardingCompleted(bool value) async {
    await _prefs.setBool(_keyOnboardingCompleted, value);
  }

  ThemeMode get themeMode {
    switch (_prefs.getString(_keyThemeMode)) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await _prefs.setString(_keyThemeMode, value);
  }

  String get profileName {
    final stored = _prefs.getString(_keyProfileName);
    if (stored == null || stored.trim().isEmpty) {
      return defaultProfileName;
    }
    return stored;
  }

  Future<void> setProfileName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _prefs.setString(_keyProfileName, trimmed);
  }

  String? get profileAvatarPath => _prefs.getString(_keyProfileAvatarPath);

  Future<void> setProfileAvatarPath(String? path) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_keyProfileAvatarPath);
    } else {
      await _prefs.setString(_keyProfileAvatarPath, path);
    }
  }

  String? get exportFolderUri => _prefs.getString(_keyExportFolderUri);

  String? get exportFolderLabel => _prefs.getString(_keyExportFolderLabel);

  bool get hasExportFolder =>
      exportFolderUri != null && exportFolderUri!.isNotEmpty;

  Future<void> setExportFolder({
    required String uri,
    required String label,
  }) async {
    await _prefs.setString(_keyExportFolderUri, uri);
    await _prefs.setString(_keyExportFolderLabel, label);
  }

  Future<void> clearExportFolder() async {
    await _prefs.remove(_keyExportFolderUri);
    await _prefs.remove(_keyExportFolderLabel);
  }
}
