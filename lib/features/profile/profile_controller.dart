import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';

/// Manages single-user local identity, theme mode, and export folder preferences.
class ProfileController extends ChangeNotifier {
  ProfileController({
    required this._preferences,
    required this._fileArchive,
    required this._safExport,
  });

  final AppPreferencesService _preferences;
  final FileArchiveService _fileArchive;
  final SafExportService _safExport;

  String get displayName => _preferences.profileName;
  String? get avatarPath => _preferences.profileAvatarPath;
  ThemeMode get themeMode => _preferences.themeMode;
  String? get exportFolderLabel => _preferences.exportFolderLabel;
  bool get hasExportFolder => _preferences.hasExportFolder;

  Future<bool> updateDisplayName(String rawName) async {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return false;
    await _preferences.setProfileName(trimmed);
    notifyListeners();
    return true;
  }

  Future<void> updateAvatarFromSourcePath(String sourceImagePath) async {
    final savedPath = await _fileArchive.saveProfileAvatar(sourceImagePath);
    await _preferences.setProfileAvatarPath(savedPath);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _preferences.setThemeMode(mode);
    notifyListeners();
  }

  Future<bool> pickExportFolder() async {
    final picked = await _safExport.pickExportFolder();
    if (picked == null) return false;
    await _preferences.setExportFolder(uri: picked.uri, label: picked.label);
    notifyListeners();
    return true;
  }

  Future<void> clearExportFolder() async {
    await _preferences.clearExportFolder();
    notifyListeners();
  }
}
