import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Paths created when archiving a scanned PDF and its first-page thumbnail.
class ArchivedFiles {
  const ArchivedFiles({
    required this.pdfPath,
    this.thumbnailPath,
  });

  final String pdfPath;
  final String? thumbnailPath;
}

/// Manages app-private PDF, thumbnail, and profile avatar files on disk.
class FileArchiveService {
  FileArchiveService({Future<Directory> Function()? baseDirectoryProvider})
      : _baseDirectoryProvider =
            baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _baseDirectoryProvider;

  Future<Directory> _documentDir(String documentId) async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(p.join(base.path, 'scans', documentId));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies a captured PDF (and optional thumbnail image) into app-private storage.
  Future<ArchivedFiles> archiveScan({
    required String documentId,
    required String sourcePdfPath,
    String? sourceThumbnailPath,
  }) async {
    final normalizedPdfSource = _stripFileScheme(sourcePdfPath);
    final sourcePdf = File(normalizedPdfSource);
    if (!await sourcePdf.exists()) {
      throw FileSystemException(
        'Scanned PDF file does not exist',
        normalizedPdfSource,
      );
    }

    final targetDir = await _documentDir(documentId);
    final targetPdfPath = p.join(targetDir.path, 'document.pdf');
    await sourcePdf.copy(targetPdfPath);

    String? targetThumbPath;
    if (sourceThumbnailPath != null && sourceThumbnailPath.isNotEmpty) {
      final normalizedThumb = _stripFileScheme(sourceThumbnailPath);
      final thumbFile = File(normalizedThumb);
      if (await thumbFile.exists()) {
        final ext = p.extension(normalizedThumb).isNotEmpty
            ? p.extension(normalizedThumb)
            : '.jpg';
        targetThumbPath = p.join(targetDir.path, 'thumb$ext');
        await thumbFile.copy(targetThumbPath);
      }
    }

    return ArchivedFiles(
      pdfPath: targetPdfPath,
      thumbnailPath: targetThumbPath,
    );
  }

  /// Removes the document's private archive directory (PDF + thumbnail).
  Future<void> deleteDocumentFiles(String documentId) async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(p.join(base.path, 'scans', documentId));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  /// Copies a user-picked avatar image into app-private storage.
  Future<String> saveProfileAvatar(String sourceImagePath) async {
    final normalized = _stripFileScheme(sourceImagePath);
    final sourceFile = File(normalized);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Avatar image does not exist', normalized);
    }
    final base = await _baseDirectoryProvider();
    final profileDir = Directory(p.join(base.path, 'profile'));
    if (!await profileDir.exists()) {
      await profileDir.create(recursive: true);
    }
    final ext = p.extension(normalized).isNotEmpty ? p.extension(normalized) : '.jpg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final targetPath = p.join(profileDir.path, 'avatar_$timestamp$ext');
    await sourceFile.copy(targetPath);

    // Clean up older avatar copies so disk usage stays bounded.
    await for (final entity in profileDir.list()) {
      if (entity is File && entity.path != targetPath) {
        await entity.delete();
      }
    }
    return targetPath;
  }

  static String _stripFileScheme(String raw) {
    if (raw.startsWith('file://')) {
      return Uri.parse(raw).toFilePath();
    }
    return raw;
  }
}
