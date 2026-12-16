import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('DocumentDatabase & FileArchiveService', () {
    late Directory tempDir;
    late DocumentDatabase db;
    late FileArchiveService archive;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('myownscanner_test_');
      db = DocumentDatabase(
        databaseFactory: databaseFactoryFfi,
        customDbPath: p.join(tempDir.path, 'test.db'),
      );
      archive = FileArchiveService(baseDirectoryProvider: () async => tempDir);
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('archives files, lists newest first, renames, and cleans up on delete', () async {
      final srcPdf1 = File(p.join(tempDir.path, 'raw1.pdf'))
        ..writeAsStringSync('%PDF-1.4 sample 1');
      final srcThumb1 = File(p.join(tempDir.path, 'raw1.jpg'))
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF]);

      final archived1 = await archive.archiveScan(
        documentId: 'doc-1',
        sourcePdfPath: srcPdf1.path,
        sourceThumbnailPath: srcThumb1.path,
      );
      expect(await File(archived1.pdfPath).exists(), isTrue);
      expect(await File(archived1.thumbnailPath!).exists(), isTrue);

      final t1 = DateTime(2026, 12, 16, 10, 0);
      final t2 = DateTime(2026, 12, 16, 11, 0);

      await db.insertDocument(
        ScannedDocument(
          id: 'doc-1',
          title: 'Annual Receipt',
          pdfPath: archived1.pdfPath,
          thumbnailPath: archived1.thumbnailPath,
          pageCount: 1,
          createdAt: t1,
          updatedAt: t1,
        ),
      );

      final srcPdf2 = File(p.join(tempDir.path, 'raw2.pdf'))
        ..writeAsStringSync('%PDF-1.4 sample 2');
      final archived2 = await archive.archiveScan(
        documentId: 'doc-2',
        sourcePdfPath: srcPdf2.path,
      );
      await db.insertDocument(
        ScannedDocument(
          id: 'doc-2',
          title: 'Apartment Lease',
          pdfPath: archived2.pdfPath,
          pageCount: 4,
          createdAt: t2,
          updatedAt: t2,
        ),
      );

      final docs = await db.listDocuments();
      expect(docs.map((d) => d.id).toList(), ['doc-2', 'doc-1']);
      expect(await db.countDocuments(), 2);

      await db.updateDocumentTitle('doc-1', 'Updated Receipt');
      final updated = await db.getDocumentById('doc-1');
      expect(updated?.title, 'Updated Receipt');

      await db.deleteDocument('doc-1');
      await archive.deleteDocumentFiles('doc-1');

      expect(await db.getDocumentById('doc-1'), isNull);
      expect(await db.countDocuments(), 1);
      expect(await File(archived1.pdfPath).exists(), isFalse);
      expect(await File(archived1.thumbnailPath!).exists(), isFalse);
    });
  });
}
