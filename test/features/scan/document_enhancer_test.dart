import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:my_own_scanner/features/scan/document_enhancer.dart';

void main() {
  group('DocumentEnhancer', () {
    late Uint8List sampleBookPage;

    setUpAll(() {
      // Simulate a slightly warm/gray book page (220, 215, 205) with light-gray
      // code text (115, 115, 115) and dark bold text (30, 30, 30).
      final canvas = img.Image(width: 200, height: 200);
      img.fill(canvas, color: img.ColorRgb8(220, 215, 205));
      img.fillRect(
        canvas,
        x1: 20,
        y1: 20,
        x2: 80,
        y2: 40,
        color: img.ColorRgb8(115, 115, 115),
      );
      img.fillRect(
        canvas,
        x1: 20,
        y1: 60,
        x2: 80,
        y2: 80,
        color: img.ColorRgb8(30, 30, 30),
      );
      sampleBookPage = Uint8List.fromList(img.encodeJpg(canvas, quality: 95));
    });

    test('Original returns untouched source bytes when unresized', () async {
      final out = await DocumentEnhancer.enhanceBytes(
        sampleBookPage,
        ScanFilter.original,
      );
      expect(identical(out, sampleBookPage), isTrue);
    });

    test('Magic lifts paper to bright white while keeping faint gray text dark and legible', () async {
      final out = await DocumentEnhancer.enhanceBytes(
        sampleBookPage,
        ScanFilter.magic,
      );
      final decoded = img.decodeImage(out)!;
      final paper = decoded.getPixel(150, 150);
      final faintCode = decoded.getPixel(50, 30);

      expect(paper.r, greaterThanOrEqualTo(245));
      expect(paper.g, greaterThanOrEqualTo(245));
      expect(paper.b, greaterThanOrEqualTo(245));
      // Faint gray text must stay clearly dark (not washed out to white!).
      expect(faintCode.r, lessThan(130));
    });

    test('Grayscale and B&W produce valid monochrome JPEG outputs', () async {
      for (final filter in [ScanFilter.grayscale, ScanFilter.blackAndWhite]) {
        final out = await DocumentEnhancer.enhanceBytes(sampleBookPage, filter);
        final decoded = img.decodeImage(out)!;
        final paper = decoded.getPixel(150, 150);
        final darkText = decoded.getPixel(50, 70);
        expect(paper.r, greaterThan(235));
        expect(darkText.r, lessThan(40));
      }
    });
  });
}
