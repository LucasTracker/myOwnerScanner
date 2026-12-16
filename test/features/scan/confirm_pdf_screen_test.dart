import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/router/app_router.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:my_own_scanner/features/scan/confirm_pdf_screen.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _ConfigurableSafBridge implements SafBridge {
  bool failCopy = false;

  @override
  Future<PickedExportFolder?> pickDirectory() async => null;

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async {
    if (failCopy) throw Exception('SAF expired');
    return '$treeUri/$fileName';
  }
}

void main() {
  sqfliteFfiInit();

  group('ConfirmPdfScreen (Task 6.2)', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late AppPreferencesService prefs;
    late _ConfigurableSafBridge safBridge;
    late LibraryController controller;
    late File samplePdf;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('confirm_pdf_test_');
      SharedPreferences.setMockInitialValues({});
      prefs = AppPreferencesService(await SharedPreferences.getInstance());
      safBridge = _ConfigurableSafBridge();
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'confirm.db'),
      );
      controller = LibraryController(
        database: db,
        fileArchive: FileArchiveService(baseDirectoryProvider: () async => tempDir),
        preferences: prefs,
        safExport: SafExportService(bridge: safBridge),
      );
      samplePdf = File(p.join(tempDir.path, 'raw.pdf'))
        ..writeAsStringSync('%PDF-1.4 sample');
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    testWidgets('saves with custom title, supports rescan, and handles empty title + SAF failure', (
      tester,
    ) async {
      await tester.runAsync(() => controller.loadDocuments());
      var rescanCount = 0;
      var savedCount = 0;

      // 1. Test rescan does not save.
      await tester.pumpWidget(
        ChangeNotifierProvider<LibraryController>.value(
          value: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: ConfirmPdfScreen(
              args: ConfirmPdfArgs(sourcePdfPath: samplePdf.path, pageCount: 2),
              saveFeedbackDuration: Duration.zero,
              nowProvider: () => DateTime(2026, 12, 16, 14, 30),
              onRescan: () => rescanCount++,
              onSaved: () => savedCount++,
            ),
          ),
        ),
      );

      expect(find.text('Confirm PDF'), findsOneWidget);
      expect(find.text('300 DPI · 2 pages'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('btn-rescan')));
      expect(rescanCount, 1);
      expect(controller.documentCount, 0);

      // 2. Clear title + configure failing SAF export -> falls back to timestamped title and preserves doc.
      await prefs.setExportFolder(
        uri: 'content://tree/broken',
        label: 'BrokenFolder',
      );
      safBridge.failCopy = true;

      await tester.enterText(find.byKey(const ValueKey('pdf-name-input')), '   ');
      await tester.tap(find.byKey(const ValueKey('btn-save-pdf')));
      for (var i = 0; i < 25 && savedCount == 0; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pumpAndSettle();

      expect(savedCount, 1);
      expect(controller.documentCount, 1);
      expect(controller.documents.first.title, 'Scan 2026-12-16 14:30');
      expect(find.textContaining('Saved to your library'), findsOneWidget);
    });
  });
}
