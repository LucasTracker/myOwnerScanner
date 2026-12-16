import 'package:flutter/foundation.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

/// Directory selection metadata returned by Android SAF.
@immutable
class PickedExportFolder {
  const PickedExportFolder({
    required this.uri,
    required this.label,
  });

  final String uri;
  final String label;
}

/// Outcome of a best-effort PDF copy to an Android SAF folder.
@immutable
class SafExportResult {
  const SafExportResult.success(this.exportedUri)
      : succeeded = true,
        errorMessage = null;

  const SafExportResult.failure(this.errorMessage)
      : succeeded = false,
        exportedUri = null;

  final bool succeeded;
  final String? exportedUri;
  final String? errorMessage;
}

/// Platform abstraction for SAF directory selection and file writing.
abstract interface class SafBridge {
  Future<PickedExportFolder?> pickDirectory();

  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  });
}

/// Production [SafBridge] backed by `saf_util` and `saf_stream`.
class AndroidSafBridge implements SafBridge {
  AndroidSafBridge({SafUtil? safUtil, SafStream? safStream})
      : _safUtil = safUtil ?? SafUtil(),
        _safStream = safStream ?? SafStream();

  final SafUtil _safUtil;
  final SafStream _safStream;

  @override
  Future<PickedExportFolder?> pickDirectory() async {
    final picked = await _safUtil.pickDirectory(
      writePermission: true,
      persistablePermission: true,
    );
    if (picked == null || picked.uri.isEmpty) return null;
    final label = picked.name.trim().isNotEmpty
        ? picked.name.trim()
        : _deriveLabelFromUri(picked.uri);
    return PickedExportFolder(uri: picked.uri, label: label);
  }

  @override
  Future<String> copyPdfToDirectory({
    required String sourcePdfPath,
    required String treeUri,
    required String fileName,
  }) async {
    final created = await _safStream.pasteLocalFile(
      sourcePdfPath,
      treeUri,
      fileName,
      'application/pdf',
      overwrite: false,
    );
    return created.uri.toString();
  }

  static String _deriveLabelFromUri(String uri) {
    final decoded = Uri.decodeFull(uri);
    final idx = decoded.lastIndexOf('/');
    if (idx != -1 && idx + 1 < decoded.length) {
      return decoded.substring(idx + 1);
    }
    return 'Selected Folder';
  }
}

/// Service for picking a SAF export folder and performing best-effort PDF copies.
class SafExportService {
  SafExportService({SafBridge? bridge}) : _bridge = bridge ?? AndroidSafBridge();

  final SafBridge _bridge;

  Future<PickedExportFolder?> pickExportFolder() async {
    try {
      return await _bridge.pickDirectory();
    } catch (_) {
      return null;
    }
  }

  /// Copies [sourcePdfPath] into [treeUri] using a sanitized `.pdf` filename.
  /// Never throws; returns [SafExportResult.failure] when SAF access fails.
  Future<SafExportResult> exportPdfToFolder({
    required String sourcePdfPath,
    required String treeUri,
    required String documentTitle,
  }) async {
    try {
      final fileName = sanitizePdfFileName(documentTitle);
      final uri = await _bridge.copyPdfToDirectory(
        sourcePdfPath: sourcePdfPath,
        treeUri: treeUri,
        fileName: fileName,
      );
      return SafExportResult.success(uri);
    } catch (error) {
      return SafExportResult.failure(
        'Could not copy PDF to the selected folder: $error',
      );
    }
  }

  /// Sanitizes a document title into a safe `.pdf` filename.
  static String sanitizePdfFileName(String title) {
    final cleaned = title
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
        .replaceAll(RegExp(r'\s+'), ' ');
    final base = cleaned.isEmpty ? 'Scan' : cleaned;
    return base.toLowerCase().endsWith('.pdf') ? base : '$base.pdf';
  }
}
