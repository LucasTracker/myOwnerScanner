import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:my_own_scanner/features/scan/high_res_pdf_builder.dart';
import 'package:my_own_scanner/features/scan/scanner_service.dart';
import 'package:path/path.dart' as p;

class _GrantedGate implements CameraPermissionGate {
  @override
  Future<CameraPermissionResult> ensureCameraPermission() async =>
      const CameraPermissionResult(granted: true);
}

class _ImageOnlyScannerAdapter implements DocumentScannerAdapter {
  _ImageOnlyScannerAdapter(this.images);
  final List<String> images;

  @override
  Future<RawScanPayload?> scan() async => RawScanPayload(
        pageCount: images.length,
        imagePaths: images,
      );
}

void main() {
  group('HighResPdfBuilder', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('highres_pdf_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('embeds full-resolution JPEG bytes into multi-page PDF without downscaling', () async {
      final image1 = img.Image(width: 2400, height: 3200);
      img.fill(image1, color: img.ColorRgb8(250, 250, 250));
      final jpgBytes = img.encodeJpg(image1, quality: 92);

      final path1 = p.join(tempDir.path, 'page1.jpg');
      final path2 = p.join(tempDir.path, 'page2.jpg');
      await File(path1).writeAsBytes(jpgBytes);
      await File(path2).writeAsBytes(jpgBytes);

      final builder = HighResPdfBuilder(
        tempDirectoryProvider: () async => tempDir,
      );
      final pdfPath = await builder.buildFromImages([path1, path2]);
      final pdfBytes = await File(pdfPath).readAsBytes();
      final pdfAscii = latin1.decode(pdfBytes);

      expect(pdfAscii.startsWith('%PDF-'), isTrue);
      // Embedded image XObjects retain the exact full 2400x3200 pixel dimensions.
      expect(pdfAscii.contains('/Width 2400'), isTrue);
      expect(pdfAscii.contains('/Height 3200'), isTrue);

      // ScannerService uses HighResPdfBuilder when ML Kit returns JPEG pages.
      final service = ScannerService(
        permissionGate: _GrantedGate(),
        scannerAdapter: _ImageOnlyScannerAdapter([path1, path2]),
        pdfFactory: builder.buildFromImages,
      );
      final outcome = await service.scanDocument();
      expect(outcome, isA<ScanSuccess>());
      final success = outcome as ScanSuccess;
      expect(success.pageCount, 2);
      expect(success.previewImagePath, path1);
      expect(await File(success.pdfPath).exists(), isTrue);
    });
  });
}
