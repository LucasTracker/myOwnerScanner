import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/features/scan/scanner_service.dart';

class _FakePermissionGate implements CameraPermissionGate {
  _FakePermissionGate(this.result);
  final CameraPermissionResult result;

  @override
  Future<CameraPermissionResult> ensureCameraPermission() async => result;
}

class _FakeScannerAdapter implements DocumentScannerAdapter {
  RawScanPayload? payload;
  Object? errorToThrow;

  @override
  Future<RawScanPayload?> scan() async {
    if (errorToThrow != null) throw errorToThrow!;
    return payload;
  }
}

void main() {
  group('ScannerService (Task 6.1)', () {
    test('returns ScanPermissionDenied when camera permission is denied', () async {
      final service = ScannerService(
        permissionGate: _FakePermissionGate(
          const CameraPermissionResult(granted: false, permanentlyDenied: true),
        ),
        scannerAdapter: _FakeScannerAdapter(),
      );

      final outcome = await service.scanDocument();
      expect(outcome, isA<ScanPermissionDenied>());
      expect((outcome as ScanPermissionDenied).permanentlyDenied, isTrue);
    });

    test('returns ScanCancelled on null result or cancel PlatformException', () async {
      final adapter = _FakeScannerAdapter();
      final service = ScannerService(
        permissionGate: _FakePermissionGate(
          const CameraPermissionResult(granted: true),
        ),
        scannerAdapter: adapter,
      );

      expect(await service.scanDocument(), isA<ScanCancelled>());

      adapter.errorToThrow = PlatformException(
        code: 'CANCELLED',
        message: 'User cancelled document scanning',
      );
      expect(await service.scanDocument(), isA<ScanCancelled>());
    });

    test('maps ML Kit result and falls back to pdfx thumbnail renderer when images empty', () async {
      final adapter = _FakeScannerAdapter()
        ..payload = const RawScanPayload(
          pdfUri: 'file:///tmp/scan.pdf',
          pageCount: 3,
          imagePaths: [],
        );

      String? renderedForPdf;
      final service = ScannerService(
        permissionGate: _FakePermissionGate(
          const CameraPermissionResult(granted: true),
        ),
        scannerAdapter: adapter,
        thumbnailRenderer: (pdfPath) async {
          renderedForPdf = pdfPath;
          return '/tmp/fallback_thumb.jpg';
        },
      );

      final outcome = await service.scanDocument();
      expect(outcome, isA<ScanSuccess>());
      final success = outcome as ScanSuccess;
      expect(success.pdfPath, '/tmp/scan.pdf');
      expect(success.pageCount, 3);
      expect(success.previewImagePath, '/tmp/fallback_thumb.jpg');
      expect(renderedForPdf, '/tmp/scan.pdf');
    });

    test('returns ScanError on unexpected PlatformException', () async {
      final adapter = _FakeScannerAdapter()
        ..errorToThrow = PlatformException(
          code: 'UNAVAILABLE',
          message: 'Play Services missing',
        );
      final service = ScannerService(
        permissionGate: _FakePermissionGate(
          const CameraPermissionResult(granted: true),
        ),
        scannerAdapter: adapter,
      );

      final outcome = await service.scanDocument();
      expect(outcome, isA<ScanError>());
      expect((outcome as ScanError).message, contains('Play Services missing'));
    });
  });
}
