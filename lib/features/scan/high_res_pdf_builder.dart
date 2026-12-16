import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Assembles a high-resolution multi-page PDF directly from full-resolution
/// scanned JPEG pages without downscaling or re-compressing image bytes.
class HighResPdfBuilder {
  HighResPdfBuilder({
    Future<Directory> Function()? tempDirectoryProvider,
  }) : _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory;

  final Future<Directory> Function() _tempDirectoryProvider;

  /// Builds a PDF embedding each image in [imagePaths] at full pixel resolution
  /// onto an A4-width (`595.28 pt`) page preserving exact aspect ratio (~300+ DPI).
  Future<String> buildFromImages(List<String> imagePaths) async {
    if (imagePaths.isEmpty) {
      throw ArgumentError.value(imagePaths, 'imagePaths', 'Must not be empty');
    }

    final document = pw.Document(
      compress: false,
      title: 'myOwnScanner Document',
    );

    for (final rawPath in imagePaths) {
      final path = rawPath.startsWith('file://')
          ? Uri.parse(rawPath).toFilePath()
          : rawPath;
      final file = File(path);
      if (!await file.exists()) {
        throw FileSystemException('Scanned page image not found', path);
      }

      final bytes = await file.readAsBytes();
      final memImage = pw.MemoryImage(bytes);
      final dims = _readImageDimensions(bytes);

      final pageFormat = dims != null && dims.$1 > 0 && dims.$2 > 0
          ? PdfPageFormat(
              PdfPageFormat.a4.width,
              PdfPageFormat.a4.width * (dims.$2 / dims.$1),
              marginAll: 0,
            )
          : PdfPageFormat.a4;

      document.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.SizedBox.expand(
            child: pw.Image(memImage, fit: pw.BoxFit.fill),
          ),
        ),
      );
    }

    final tempDir = await _tempDirectoryProvider();
    final outPath = p.join(
      tempDir.path,
      'highres_scan_${DateTime.now().microsecondsSinceEpoch}.pdf',
    );
    final pdfBytes = await document.save();
    await File(outPath).writeAsBytes(pdfBytes, flush: true);
    return outPath;
  }

  /// Fast header-only parser for JPEG and PNG pixel dimensions `(width, height)`.
  static (int, int)? _readImageDimensions(Uint8List bytes) {
    // PNG: 8-byte signature + IHDR chunk (width at 16..20, height at 20..24)
    if (bytes.length >= 24 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      final bd = ByteData.sublistView(bytes);
      return (bd.getUint32(16), bd.getUint32(20));
    }

    // JPEG: scan SOF0/SOF1/SOF2 markers
    if (bytes.length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      var i = 2;
      while (i + 8 < bytes.length) {
        if (bytes[i] != 0xFF) {
          i++;
          continue;
        }
        final marker = bytes[i + 1];
        if (marker == 0xD8 || marker == 0xD9 || marker == 0x01) {
          i += 2;
          continue;
        }
        final length = (bytes[i + 2] << 8) | bytes[i + 3];
        if (marker == 0xC0 || marker == 0xC1 || marker == 0xC2) {
          final height = (bytes[i + 5] << 8) | bytes[i + 6];
          final width = (bytes[i + 7] << 8) | bytes[i + 8];
          return (width, height);
        }
        if (length < 2) break;
        i += 2 + length;
      }
    }
    return null;
  }
}
