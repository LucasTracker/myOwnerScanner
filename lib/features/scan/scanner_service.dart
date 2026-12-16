import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:my_own_scanner/features/scan/high_res_pdf_builder.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:permission_handler/permission_handler.dart';

/// Camera permission status returned by [CameraPermissionGate].
@immutable
class CameraPermissionResult {
  const CameraPermissionResult({
    required this.granted,
    this.permanentlyDenied = false,
  });

  final bool granted;
  final bool permanentlyDenied;
}

/// Raw capture payload returned by [DocumentScannerAdapter].
@immutable
class RawScanPayload {
  const RawScanPayload({
    this.pdfUri,
    this.pageCount = 1,
    this.imagePaths = const [],
  });

  final String? pdfUri;
  final int pageCount;
  final List<String> imagePaths;
}

/// High-level scan outcome consumed by the UI.
sealed class ScanOutcome {
  const ScanOutcome();
}

final class ScanSuccess extends ScanOutcome {
  const ScanSuccess({
    required this.pdfPath,
    required this.pageCount,
    this.previewImagePath,
    this.imagePaths = const [],
  });

  final String pdfPath;
  final int pageCount;
  final String? previewImagePath;
  final List<String> imagePaths;
}

final class ScanCancelled extends ScanOutcome {
  const ScanCancelled();
}

final class ScanPermissionDenied extends ScanOutcome {
  const ScanPermissionDenied({required this.permanentlyDenied});

  final bool permanentlyDenied;
}

final class ScanError extends ScanOutcome {
  const ScanError(this.message);

  final String message;
}

/// Abstraction over OS camera permission checks for testability.
abstract interface class CameraPermissionGate {
  Future<CameraPermissionResult> ensureCameraPermission();
}

class AndroidCameraPermissionGate implements CameraPermissionGate {
  @override
  Future<CameraPermissionResult> ensureCameraPermission() async {
    var status = await Permission.camera.status;
    if (status.isGranted) {
      return const CameraPermissionResult(granted: true);
    }
    status = await Permission.camera.request();
    return CameraPermissionResult(
      granted: status.isGranted,
      permanentlyDenied: status.isPermanentlyDenied,
    );
  }
}

/// Abstraction over Google ML Kit Document Scanner for testability.
abstract interface class DocumentScannerAdapter {
  Future<RawScanPayload?> scan();
}

class MlKitDocumentScannerAdapter implements DocumentScannerAdapter {
  MlKitDocumentScannerAdapter({this.pageLimit = 50});

  final int pageLimit;

  @override
  Future<RawScanPayload?> scan() async {
    // Use ScannerMode.base to get full-resolution cropped/dewarped camera frames
    // without ML Kit's aggressive stain-removal pass eroding faint text.
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: const {DocumentFormat.jpeg},
        mode: ScannerMode.base,
        pageLimit: pageLimit,
        isGalleryImport: true,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      final images = result.images ?? const <String>[];
      return RawScanPayload(
        pdfUri: result.pdf?.uri,
        pageCount: images.isNotEmpty
            ? images.length
            : (result.pdf?.pageCount ?? 1),
        imagePaths: images,
      );
    } finally {
      await scanner.close();
    }
  }
}

/// Renders page 1 of a PDF to a temporary JPEG file when no JPEG preview was supplied.
typedef PdfThumbnailRenderer = Future<String?> Function(String pdfPath);

Future<String?> defaultPdfThumbnailRenderer(String pdfPath) async {
  PdfDocument? doc;
  PdfPage? page;
  try {
    doc = await PdfDocument.openFile(pdfPath);
    if (doc.pagesCount < 1) return null;
    page = await doc.getPage(1);
    final rendered = await page.render(
      width: 600,
      height: (600 * (page.height / page.width)).roundToDouble(),
      format: PdfPageImageFormat.jpeg,
      backgroundColor: '#FFFFFF',
    );
    if (rendered == null || rendered.bytes.isEmpty) return null;
    final tempDir = await getTemporaryDirectory();
    final outPath = p.join(
      tempDir.path,
      'scan_thumb_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await File(outPath).writeAsBytes(rendered.bytes, flush: true);
    return outPath;
  } catch (_) {
    return null;
  } finally {
    await page?.close();
    await doc?.close();
  }
}

/// Builds a high-resolution PDF from full-resolution captured JPEG page paths.
typedef HighResPdfFactory = Future<String> Function(List<String> imagePaths);

/// Coordinates camera permission gating, ML Kit scanning, high-resolution PDF
/// assembly, and thumbnail fallback.
class ScannerService {
  ScannerService({
    CameraPermissionGate? permissionGate,
    DocumentScannerAdapter? scannerAdapter,
    PdfThumbnailRenderer? thumbnailRenderer,
    HighResPdfFactory? pdfFactory,
  })  : _permissionGate = permissionGate ?? AndroidCameraPermissionGate(),
        _scannerAdapter = scannerAdapter ?? MlKitDocumentScannerAdapter(),
        _thumbnailRenderer = thumbnailRenderer ?? defaultPdfThumbnailRenderer,
        _pdfFactory = pdfFactory ?? HighResPdfBuilder().buildFromImages;

  final CameraPermissionGate _permissionGate;
  final DocumentScannerAdapter _scannerAdapter;
  final PdfThumbnailRenderer _thumbnailRenderer;
  final HighResPdfFactory _pdfFactory;

  Future<ScanOutcome> scanDocument() async {
    final perm = await _permissionGate.ensureCameraPermission();
    if (!perm.granted) {
      return ScanPermissionDenied(permanentlyDenied: perm.permanentlyDenied);
    }

    try {
      final payload = await _scannerAdapter.scan();
      if (payload == null) {
        return const ScanCancelled();
      }

      final normalizedImages =
          payload.imagePaths.map(_normalizePath).where((p) => p.isNotEmpty).toList();
      final hasPdfUri =
          payload.pdfUri != null && payload.pdfUri!.trim().isNotEmpty;

      if (normalizedImages.isEmpty && !hasPdfUri) {
        return const ScanCancelled();
      }

      // Prefer building a lossless full-resolution PDF directly from ML Kit's
      // high-res JPEG pages instead of ML Kit's downscaled/compressed PDF.
      final String pdfPath;
      final int pageCount;
      if (normalizedImages.isNotEmpty) {
        pdfPath = await _pdfFactory(normalizedImages);
        pageCount = normalizedImages.length;
      } else {
        pdfPath = _normalizePath(payload.pdfUri!);
        pageCount = payload.pageCount < 1 ? 1 : payload.pageCount;
      }

      String? previewPath =
          normalizedImages.isNotEmpty ? normalizedImages.first : null;
      previewPath ??= await _thumbnailRenderer(pdfPath);

      return ScanSuccess(
        pdfPath: pdfPath,
        pageCount: pageCount,
        previewImagePath: previewPath,
        imagePaths: normalizedImages,
      );
    } on PlatformException catch (e) {
      final combined = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (combined.contains('cancel') || combined.contains('user')) {
        return const ScanCancelled();
      }
      return ScanError(
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Document scanner unavailable. Ensure Google Play Services is enabled.',
      );
    } catch (e) {
      return ScanError('Unable to complete scan: $e');
    }
  }

  static String _normalizePath(String raw) {
    if (raw.startsWith('file://')) {
      return Uri.parse(raw).toFilePath();
    }
    return raw;
  }
}
