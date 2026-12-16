import 'package:flutter/foundation.dart';
import 'package:my_own_scanner/core/storage/app_preferences_service.dart';
import 'package:my_own_scanner/core/storage/document_database.dart';
import 'package:my_own_scanner/core/storage/file_archive_service.dart';
import 'package:my_own_scanner/core/storage/saf_export_service.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:uuid/uuid.dart';

/// Outcome returned when saving a newly scanned PDF into the local archive.
@immutable
class SaveDocumentOutcome {
  const SaveDocumentOutcome({
    required this.document,
    this.exportWarning,
  });

  final ScannedDocument document;
  final String? exportWarning;
}

/// Manages the user's offline document archive and notifies UI listeners.
class LibraryController extends ChangeNotifier {
  LibraryController({
    required this._database,
    required this._fileArchive,
    required this._preferences,
    required this._safExport,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final DocumentDatabase _database;
  final FileArchiveService _fileArchive;
  final AppPreferencesService _preferences;
  final SafExportService _safExport;
  final Uuid _uuid;

  List<ScannedDocument> _documents = const [];
  bool _isLoading = false;
  bool _initialized = false;

  List<ScannedDocument> get documents => List.unmodifiable(_documents);
  bool get isLoading => _isLoading;
  bool get isInitialized => _initialized;
  int get documentCount => _documents.length;
  bool get isEmpty => _documents.isEmpty;

  ScannedDocument? getById(String id) {
    for (final doc in _documents) {
      if (doc.id == id) return doc;
    }
    return null;
  }

  Future<void> loadDocuments() async {
    _isLoading = true;
    notifyListeners();
    try {
      _documents = await _database.listDocuments();
      _initialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Archives [sourcePdfPath] and optional [sourceThumbnailPath], inserts into
  /// SQLite, and performs a best-effort copy to the configured SAF export folder.
  Future<SaveDocumentOutcome> saveScannedDocument({
    required String title,
    required String sourcePdfPath,
    String? sourceThumbnailPath,
    required int pageCount,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final resolvedTitle = resolveTitle(title, timestamp);
    final id = _uuid.v4();

    final archived = await _fileArchive.archiveScan(
      documentId: id,
      sourcePdfPath: sourcePdfPath,
      sourceThumbnailPath: sourceThumbnailPath,
    );

    String? exportedUri;
    String? exportWarning;
    final folderUri = _preferences.exportFolderUri;
    if (folderUri != null && folderUri.isNotEmpty) {
      final exportResult = await _safExport.exportPdfToFolder(
        sourcePdfPath: archived.pdfPath,
        treeUri: folderUri,
        documentTitle: resolvedTitle,
      );
      if (exportResult.succeeded) {
        exportedUri = exportResult.exportedUri;
      } else {
        exportWarning =
            'Saved to your library, but could not copy to your export folder.';
      }
    }

    final doc = ScannedDocument(
      id: id,
      title: resolvedTitle,
      pdfPath: archived.pdfPath,
      thumbnailPath: archived.thumbnailPath,
      pageCount: pageCount < 1 ? 1 : pageCount,
      createdAt: timestamp,
      updatedAt: timestamp,
      exportedUri: exportedUri,
    );

    await _database.insertDocument(doc);
    _documents = await _database.listDocuments();
    notifyListeners();

    return SaveDocumentOutcome(
      document: doc,
      exportWarning: exportWarning,
    );
  }

  Future<bool> renameDocument(String id, String rawTitle) async {
    final trimmed = rawTitle.trim();
    if (trimmed.isEmpty) return false;
    await _database.updateDocumentTitle(id, trimmed);
    _documents = await _database.listDocuments();
    notifyListeners();
    return true;
  }

  Future<void> deleteDocument(String id) async {
    await _database.deleteDocument(id);
    await _fileArchive.deleteDocumentFiles(id);
    _documents = await _database.listDocuments();
    notifyListeners();
  }

  Future<SafExportResult> exportDocumentToFolder(
    ScannedDocument document,
    String treeUri,
  ) async {
    final result = await _safExport.exportPdfToFolder(
      sourcePdfPath: document.pdfPath,
      treeUri: treeUri,
      documentTitle: document.title,
    );
    if (result.succeeded) {
      await _database.updateExportedUri(document.id, result.exportedUri);
      _documents = await _database.listDocuments();
      notifyListeners();
    }
    return result;
  }

  /// Generates a clean fallback timestamped title when the input is blank.
  static String defaultTitleFor(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Scan ${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }

  static String resolveTitle(String rawTitle, DateTime time) {
    final trimmed = rawTitle.trim();
    return trimmed.isEmpty ? defaultTitleFor(time) : trimmed;
  }
}
