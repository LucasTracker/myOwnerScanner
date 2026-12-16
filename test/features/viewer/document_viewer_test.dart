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
import 'package:my_own_scanner/features/viewer/document_viewer_screen.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeSafBridge implements SafBridge {
  int copyCount = 0;

  @override
  Future<PickedExportFolder?> pickDirectory() async =>
      const PickedExportFolder(uri: 'content://tree/exports', label: 'Exports');

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async {
    copyCount++;
    return '$treeUri/$fileName';
  }
}

Future<void> _pumpRealAsync(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();

  group('DocumentViewerScreen (Tasks 7.1-7.2)', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late AppPreferencesService prefs;
    late _FakeSafBridge safBridge;
    late SafExportService saf;
    late LibraryController controller;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('viewer_test_');
      SharedPreferences.setMockInitialValues({});
      prefs = AppPreferencesService(await SharedPreferences.getInstance());
      safBridge = _FakeSafBridge();
      saf = SafExportService(bridge: safBridge);
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'viewer.db'),
      );
      controller = LibraryController(
        database: db,
        fileArchive: FileArchiveService(baseDirectoryProvider: () async => tempDir),
        preferences: prefs,
        safExport: saf,
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    testWidgets('shows multi-page indicator, shares, exports, renames with validation, and deletes with confirmation', (
      tester,
    ) async {
      final rawPdf = File(p.join(tempDir.path, 'lease.pdf'))
        ..writeAsStringSync('%PDF-1.4 lease');

      late ScannedDocument doc;
      await tester.runAsync(() async {
        doc = (await controller.saveScannedDocument(
          title: 'Apartment Lease',
          sourcePdfPath: rawPdf.path,
          pageCount: 4,
        ))
            .document;
      });

      ScannedDocument? sharedDoc;
      var deletedCallbackCalled = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<LibraryController>.value(
          value: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: DocumentViewerScreen(
              documentId: doc.id,
              preferences: prefs,
              safExport: saf,
              onDeleted: () => deletedCallbackCalled = true,
              shareHandler: (d) async => sharedDoc = d,
              pdfSurfaceBuilder: (context, path, onPageChanged) => Center(
                child: TextButton(
                  key: const ValueKey('btn-next-page'),
                  onPressed: () => onPageChanged(2, 4),
                  child: Text('Rendered $path'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Apartment Lease'), findsOneWidget);
      expect(find.text('Page 1 of 4'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('btn-next-page')));
      await tester.pump();
      expect(find.text('Page 2 of 4'), findsOneWidget);

      // Share invokes handler.
      await tester.tap(find.byKey(const ValueKey('btn-viewer-share')));
      await tester.pump();
      expect(sharedDoc?.id, doc.id);

      // Export picks folder and copies PDF.
      await tester.tap(find.byKey(const ValueKey('btn-viewer-export')));
      await _pumpRealAsync(tester);
      expect(safBridge.copyCount, 1);

      // Rename rejects empty title, then accepts valid title.
      await tester.tap(find.byKey(const ValueKey('btn-viewer-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu-rename')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('rename-input')), '   ');
      await tester.tap(find.byKey(const ValueKey('btn-confirm-rename')));
      await tester.pumpAndSettle();
      expect(find.text('Title cannot be empty'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('rename-input')),
        'Signed Lease 2026',
      );
      await tester.tap(find.byKey(const ValueKey('btn-confirm-rename')));
      await _pumpRealAsync(tester);
      expect(find.text('Signed Lease 2026'), findsOneWidget);

      // Delete cancel keeps document intact.
      await tester.tap(find.byKey(const ValueKey('btn-viewer-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('btn-cancel-delete')));
      await tester.pumpAndSettle();
      expect(controller.documentCount, 1);
      expect(deletedCallbackCalled, isFalse);

      // Delete confirm removes document & invokes onDeleted.
      await tester.tap(find.byKey(const ValueKey('btn-viewer-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('btn-confirm-delete')));
      await _pumpRealAsync(tester);

      expect(controller.documentCount, 0);
      expect(deletedCallbackCalled, isTrue);
    });

    testWidgets('shows missing-file error state and removes broken entry', (
      tester,
    ) async {
      final now = DateTime(2026, 12, 16);
      await tester.runAsync(() async {
        await db.insertDocument(
          ScannedDocument(
            id: 'broken-1',
            title: 'Lost Scan',
            pdfPath: p.join(tempDir.path, 'does_not_exist.pdf'),
            pageCount: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await controller.loadDocuments();
      });

      var removed = false;
      await tester.pumpWidget(
        ChangeNotifierProvider<LibraryController>.value(
          value: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: DocumentViewerScreen(
              documentId: 'broken-1',
              preferences: prefs,
              safExport: saf,
              onDeleted: () => removed = true,
            ),
          ),
        ),
      );

      expect(find.textContaining('missing or unreadable'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('btn-remove-broken')));
      await _pumpRealAsync(tester);

      expect(removed, isTrue);
      expect(controller.documentCount, 0);
    });
  });
}
