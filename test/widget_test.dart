import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/app.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/features/scan/scanner_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoopSafBridge implements SafBridge {
  @override
  Future<PickedExportFolder?> pickDirectory() async => null;

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async => '$treeUri/$fileName';
}

class _CancelledScannerAdapter implements DocumentScannerAdapter {
  @override
  Future<RawScanPayload?> scan() async => null;
}

class _GrantedPermissionGate implements CameraPermissionGate {
  @override
  Future<CameraPermissionResult> ensureCameraPermission() async =>
      const CameraPermissionResult(granted: true);
}

void main() {
  sqfliteFfiInit();

  group('MyOwnScannerApp smoke test', () {
    late Directory tempDir;
    late AppPreferencesService prefs;
    late DocumentDatabase db;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('app_smoke_test_');
      SharedPreferences.setMockInitialValues({});
      prefs = AppPreferencesService(await SharedPreferences.getInstance());
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'smoke.db'),
      );
      await db.listDocuments();
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets('Intro -> Splash -> Empty Scans -> Profile', (tester) async {
      await tester.pumpWidget(
        MyOwnScannerApp(
          preferences: prefs,
          database: db,
          fileArchive:
              FileArchiveService(baseDirectoryProvider: () async => tempDir),
          safExport: SafExportService(bridge: _NoopSafBridge()),
          scannerService: ScannerService(
            permissionGate: _GrantedPermissionGate(),
            scannerAdapter: _CancelledScannerAdapter(),
          ),
          splashMinDuration: Duration.zero,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Instant PDF Capture'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('btn-start-scanning')));
      for (var i = 0; i < 15 && find.text('Nothing Scanned Yet').evaluate().isEmpty; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
      }
      await tester.pumpAndSettle();

      expect(find.text('Nothing Scanned Yet'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-profile')));
      await tester.pumpAndSettle();
      expect(find.text('Your Profile'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
    });
  });
}
