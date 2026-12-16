import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/features/library/home_screen.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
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

void main() {
  sqfliteFfiInit();

  group('HomeScreen, DocumentsScreen & EmptyScansScreen (Tasks 5.1-5.2)', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late LibraryController controller;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('library_ui_test_');
      SharedPreferences.setMockInitialValues({});
      final prefs = AppPreferencesService(await SharedPreferences.getInstance());
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'lib.db'),
      );
      controller = LibraryController(
        database: db,
        fileArchive: FileArchiveService(baseDirectoryProvider: () async => tempDir),
        preferences: prefs,
        safExport: SafExportService(bridge: _NoopSafBridge()),
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    testWidgets(
      'transitions empty -> populated newest-first -> card tap -> empty on delete',
      (tester) async {
        await tester.runAsync(() => controller.loadDocuments());

        ScannedDocument? tapped;
        var captureTaps = 0;

        await tester.pumpWidget(
          ChangeNotifierProvider<LibraryController>.value(
            value: controller,
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: HomeScreen(
                  onDocumentTap: (doc) => tapped = doc,
                  onCaptureFirstPage: () => captureTaps++,
                ),
              ),
            ),
          ),
        );

        // Empty state visible initially.
        expect(find.text('Nothing Scanned Yet'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('btn-capture-first')));
        expect(captureTaps, 1);

        // Save two documents with distinct timestamps.
        final pdf1 = File(p.join(tempDir.path, 'p1.pdf'))
          ..writeAsStringSync('%PDF-1.4 one');
        final pdf2 = File(p.join(tempDir.path, 'p2.pdf'))
          ..writeAsStringSync('%PDF-1.4 two');

        late ScannedDocument first;
        late ScannedDocument second;
        await tester.runAsync(() async {
          first = (await controller.saveScannedDocument(
            title: 'Annual Receipt',
            sourcePdfPath: pdf1.path,
            pageCount: 1,
            now: DateTime(2026, 12, 16, 9, 0),
          ))
              .document;
          second = (await controller.saveScannedDocument(
            title: 'Apartment Lease',
            sourcePdfPath: pdf2.path,
            pageCount: 3,
            now: DateTime(2026, 12, 16, 10, 0),
          ))
              .document;
        });
        await tester.pumpAndSettle();

        expect(find.text('All Scans'), findsOneWidget);
        expect(find.text('Annual Receipt'), findsOneWidget);
        expect(find.text('Apartment Lease'), findsOneWidget);
        expect(find.text('3p'), findsOneWidget);

        // Newest card ("Apartment Lease") should appear before older card ("Annual Receipt").
        final leasePos = tester.getTopLeft(find.text('Apartment Lease'));
        final receiptPos = tester.getTopLeft(find.text('Annual Receipt'));
        expect(leasePos.dx < receiptPos.dx || leasePos.dy < receiptPos.dy, isTrue);

        // Tap card -> opens viewer callback.
        await tester.tap(find.byKey(ValueKey('doc-card-${second.id}')));
        expect(tapped?.id, second.id);

        // Delete both -> returns to EmptyScansScreen.
        await tester.runAsync(() async {
          await controller.deleteDocument(first.id);
          await controller.deleteDocument(second.id);
        });
        await tester.pumpAndSettle();
        expect(find.text('Nothing Scanned Yet'), findsOneWidget);
      },
    );
  });
}
