import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/onboarding/intro_screen.dart';
import 'package:my_own_scanner/features/onboarding/splash_screen.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeSafBridge implements SafBridge {
  PickedExportFolder? picked;

  @override
  Future<PickedExportFolder?> pickDirectory() async => picked;

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async => '$treeUri/$fileName';
}

void main() {
  sqfliteFfiInit();

  group('IntroScreen (Task 4.1)', () {
    testWidgets('updates camera and folder cards and allows skipping folder', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AppPreferencesService(await SharedPreferences.getInstance());
      final safBridge = _FakeSafBridge()
        ..picked = const PickedExportFolder(
          uri: 'content://tree/scans',
          label: 'myOwnScanner',
        );
      final saf = SafExportService(bridge: safBridge);

      var completed = false;
      var cameraGrantResult = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: IntroScreen(
            preferences: prefs,
            safExport: saf,
            requestCameraPermission: () async => cameraGrantResult,
            onComplete: () => completed = true,
          ),
        ),
      );

      expect(find.text('Instant PDF Capture'), findsOneWidget);
      expect(find.text('Tap to allow'), findsNWidgets(2));

      // Deny camera first -> stays ungranted and shows snackbar.
      await tester.tap(find.byKey(const ValueKey('card-cam')));
      await tester.pumpAndSettle();
      expect(find.text('Allowed'), findsNothing);
      expect(find.textContaining('Camera access is needed'), findsOneWidget);

      // Grant camera -> updates card status.
      cameraGrantResult = true;
      await tester.tap(find.byKey(const ValueKey('card-cam')));
      await tester.pumpAndSettle();
      expect(find.text('Allowed'), findsOneWidget);

      // Skip folder selection and tap Start Scanning -> succeeds.
      await tester.tap(find.byKey(const ValueKey('btn-start-scanning')));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(prefs.onboardingCompleted, isTrue);
      expect(prefs.hasExportFolder, isFalse);

      // Selecting folder persists label.
      await tester.tap(find.byKey(const ValueKey('card-dir')));
      await tester.pumpAndSettle();
      expect(find.text('Folder: myOwnScanner'), findsOneWidget);
      expect(prefs.exportFolderLabel, 'myOwnScanner');
    });
  });

  group('SplashScreen (Task 4.2)', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late LibraryController controller;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('splash_test_');
      SharedPreferences.setMockInitialValues({});
      final prefs = AppPreferencesService(await SharedPreferences.getInstance());
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'splash.db'),
      );
      controller = LibraryController(
        database: db,
        fileArchive: FileArchiveService(baseDirectoryProvider: () async => tempDir),
        preferences: prefs,
        safExport: SafExportService(bridge: _FakeSafBridge()),
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    testWidgets('loads empty library and signals ready', (tester) async {
      var ready = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SplashScreen(
            libraryController: controller,
            minDisplayDuration: Duration.zero,
            onReady: () => ready = true,
          ),
        ),
      );
      expect(find.text('Loading Library'), findsOneWidget);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      expect(ready, isTrue);
      expect(controller.isEmpty, isTrue);
    });

    testWidgets('loads populated library and signals ready', (tester) async {
      final now = DateTime(2026, 12, 16);
      await tester.runAsync(() async {
        await db.insertDocument(
          ScannedDocument(
            id: 'doc-1',
            title: 'Receipt',
            pdfPath: p.join(tempDir.path, 'doc.pdf'),
            pageCount: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
      });

      var ready = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SplashScreen(
            libraryController: controller,
            minDisplayDuration: Duration.zero,
            onReady: () => ready = true,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      expect(ready, isTrue);
      expect(controller.documentCount, 1);
    });
  });
}
