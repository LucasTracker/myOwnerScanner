import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSafBridge implements SafBridge {
  PickedExportFolder? folderToReturn;
  String? uriToReturn;
  bool shouldThrowOnCopy = false;
  String? lastCopiedFileName;

  @override
  Future<PickedExportFolder?> pickDirectory() async => folderToReturn;

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async {
    if (shouldThrowOnCopy) {
      throw Exception('Permission revoked');
    }
    lastCopiedFileName = fileName;
    return uriToReturn ?? '$treeUri/$fileName';
  }
}

void main() {
  group('AppPreferencesService', () {
    test('persists onboarding, theme, profile, and export folder', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppPreferencesService(prefs);

      expect(service.onboardingCompleted, isFalse);
      expect(service.themeMode, ThemeMode.light);
      expect(service.profileName, AppPreferencesService.defaultProfileName);
      expect(service.hasExportFolder, isFalse);

      await service.setOnboardingCompleted(true);
      await service.setThemeMode(ThemeMode.dark);
      await service.setProfileName('Sofia Ribeiro');
      await service.setProfileAvatarPath('/data/avatar.jpg');
      await service.setExportFolder(
        uri: 'content://tree/primary:Documents/myOwnScanner',
        label: 'myOwnScanner',
      );

      expect(service.onboardingCompleted, isTrue);
      expect(service.themeMode, ThemeMode.dark);
      expect(service.profileName, 'Sofia Ribeiro');
      expect(service.profileAvatarPath, '/data/avatar.jpg');
      expect(service.hasExportFolder, isTrue);
      expect(service.exportFolderLabel, 'myOwnScanner');

      await service.clearExportFolder();
      expect(service.hasExportFolder, isFalse);
      expect(service.exportFolderUri, isNull);
    });
  });

  group('SafExportService', () {
    test('sanitizes filenames and reports success or graceful failure', () async {
      final bridge = _FakeSafBridge()
        ..folderToReturn = const PickedExportFolder(
          uri: 'content://tree/docs',
          label: 'Documents',
        );
      final service = SafExportService(bridge: bridge);

      final folder = await service.pickExportFolder();
      expect(folder?.label, 'Documents');

      final ok = await service.exportPdfToFolder(
        sourcePdfPath: '/tmp/doc.pdf',
        treeUri: folder!.uri,
        documentTitle: 'Invoice: 2026/12',
      );
      expect(ok.succeeded, isTrue);
      expect(bridge.lastCopiedFileName, 'Invoice_ 2026_12.pdf');

      bridge.shouldThrowOnCopy = true;
      final fail = await service.exportPdfToFolder(
        sourcePdfPath: '/tmp/doc.pdf',
        treeUri: folder.uri,
        documentTitle: 'Broken Export',
      );
      expect(fail.succeeded, isFalse);
      expect(fail.errorMessage, contains('Permission revoked'));
    });
  });
}
