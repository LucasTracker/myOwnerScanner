import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Post-capture document enhancement presets shown on the Confirm PDF screen.
enum ScanFilter {
  magic('Magic'),
  original('Original'),
  grayscale('Grayscale'),
  blackAndWhite('B&W');

  const ScanFilter(this.label);
  final String label;
}

class _EnhanceTask {
  const _EnhanceTask({
    required this.bytes,
    required this.filter,
    this.maxDimension,
  });

  final Uint8List bytes;
  final ScanFilter filter;
  final int? maxDimension;
}

/// CamScanner-style document image enhancer using local background illumination
/// estimation & division so book-spine shadows turn into crisp pure-white paper
/// while preserving thin monospace text and diagram shading.
class DocumentEnhancer {
  /// Returns enhanced JPEG bytes for [sourceBytes] in a background isolate.
  /// When [filter] is [ScanFilter.original] and [maxDimension] is null, returns
  /// [sourceBytes] untouched with zero re-encoding loss.
  static Future<Uint8List> enhanceBytes(
    Uint8List sourceBytes,
    ScanFilter filter, {
    int? maxDimension,
  }) async {
    if (filter == ScanFilter.original && maxDimension == null) {
      return sourceBytes;
    }
    return compute(
      _runEnhance,
      _EnhanceTask(
        bytes: sourceBytes,
        filter: filter,
        maxDimension: maxDimension,
      ),
    );
  }

  /// Enhances [sourcePath] at full resolution and writes a high-quality JPEG
  /// (quality 94) into [outputDir]. Returns [sourcePath] directly for [ScanFilter.original].
  static Future<String> enhanceFile({
    required String sourcePath,
    required ScanFilter filter,
    required Directory outputDir,
    required int pageIndex,
  }) async {
    if (filter == ScanFilter.original) {
      return sourcePath;
    }
    final raw = await File(sourcePath).readAsBytes();
    final enhanced = await enhanceBytes(raw, filter);
    final outPath = p.join(
      outputDir.path,
      'enhanced_${filter.name}_${pageIndex}_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await File(outPath).writeAsBytes(enhanced, flush: true);
    return outPath;
  }

  static Uint8List _runEnhance(_EnhanceTask task) {
    var decoded = img.decodeImage(task.bytes);
    if (decoded == null) return task.bytes;

    decoded = img.bakeOrientation(decoded);

    if (task.maxDimension != null) {
      final longest =
          decoded.width > decoded.height ? decoded.width : decoded.height;
      if (longest > task.maxDimension!) {
        final scale = task.maxDimension! / longest;
        decoded = img.copyResize(
          decoded,
          width: (decoded.width * scale).round(),
          height: (decoded.height * scale).round(),
          interpolation: img.Interpolation.linear,
        );
      }
    }

    if (task.filter == ScanFilter.original) {
      return Uint8List.fromList(img.encodeJpg(decoded, quality: 92));
    }

    // Step 1: Estimate smooth local paper illumination field on a small grid.
    final bgField = _estimateBackgroundField(decoded);

    final w = decoded.width;
    final h = decoded.height;
    final bgW = bgField.width;
    final bgH = bgField.height;
    final scaleX = (bgW - 1) / math.max(1, w - 1);
    final scaleY = (bgH - 1) / math.max(1, h - 1);

    // Step 2: Divide each pixel by its local background illumination & apply
    // a clean document tone curve tuned for each preset.
    for (var y = 0; y < h; y++) {
      final gy = y * scaleY;
      final y0 = gy.floor().clamp(0, bgH - 1);
      final y1 = (y0 + 1).clamp(0, bgH - 1);
      final fy = gy - y0;

      for (var x = 0; x < w; x++) {
        final gx = x * scaleX;
        final x0 = gx.floor().clamp(0, bgW - 1);
        final x1 = (x0 + 1).clamp(0, bgW - 1);
        final fx = gx - x0;

        final p00 = bgField.getPixel(x0, y0);
        final p10 = bgField.getPixel(x1, y0);
        final p01 = bgField.getPixel(x0, y1);
        final p11 = bgField.getPixel(x1, y1);

        final bgR = _bilerp(
          p00.r.toDouble(),
          p10.r.toDouble(),
          p01.r.toDouble(),
          p11.r.toDouble(),
          fx,
          fy,
        );
        final bgG = _bilerp(
          p00.g.toDouble(),
          p10.g.toDouble(),
          p01.g.toDouble(),
          p11.g.toDouble(),
          fx,
          fy,
        );
        final bgB = _bilerp(
          p00.b.toDouble(),
          p10.b.toDouble(),
          p01.b.toDouble(),
          p11.b.toDouble(),
          fx,
          fy,
        );

        final px = decoded.getPixel(x, y);
        final nr = (px.r / math.max(bgR, 24.0)).clamp(0.0, 1.2);
        final ng = (px.g / math.max(bgG, 24.0)).clamp(0.0, 1.2);
        final nb = (px.b / math.max(bgB, 24.0)).clamp(0.0, 1.2);

        switch (task.filter) {
          case ScanFilter.magic:
            final r = _documentCurve(nr, blackCeil: 0.25, whiteFloor: 0.90, gamma: 1.55);
            final g = _documentCurve(ng, blackCeil: 0.25, whiteFloor: 0.90, gamma: 1.55);
            final b = _documentCurve(nb, blackCeil: 0.25, whiteFloor: 0.90, gamma: 1.55);
            px
              ..r = r
              ..g = g
              ..b = b;
          case ScanFilter.grayscale:
            final lum = 0.299 * nr + 0.587 * ng + 0.114 * nb;
            final v = _documentCurve(lum, blackCeil: 0.26, whiteFloor: 0.90, gamma: 1.50);
            px
              ..r = v
              ..g = v
              ..b = v;
          case ScanFilter.blackAndWhite:
            final lum = 0.299 * nr + 0.587 * ng + 0.114 * nb;
            final v = _documentCurve(lum, blackCeil: 0.44, whiteFloor: 0.85, gamma: 1.95);
            px
              ..r = v
              ..g = v
              ..b = v;
          case ScanFilter.original:
            break;
        }
      }
    }

    // Step 3: Gentle unsharp sharpening so text edges look crisp and printed.
    if (task.filter == ScanFilter.magic || task.filter == ScanFilter.grayscale) {
      decoded = img.convolution(
        decoded,
        filter: [
          0, -0.25, 0,
          -0.25, 2.0, -0.25,
          0, -0.25, 0,
        ],
        div: 1,
      );
    }

    return Uint8List.fromList(img.encodeJpg(decoded, quality: 94));
  }

  /// Estimates the smooth local paper background illumination by downscaling,
  /// applying morphological max-dilation (which removes ink strokes while
  /// keeping paper brightness), and smoothing with box blurs.
  static img.Image _estimateBackgroundField(img.Image src) {
    const targetMax = 64;
    final longest = math.max(src.width, src.height);
    final scale = longest > targetMax ? targetMax / longest : 1.0;
    var small = img.copyResize(
      src,
      width: math.max(16, (src.width * scale).round()),
      height: math.max(16, (src.height * scale).round()),
      interpolation: img.Interpolation.average,
    );

    // 6 passes of 3x3 max dilation on a 64px grid bridge both thin text and
    // large shaded diagram boxes so only smooth paper illumination remains.
    for (var pass = 0; pass < 6; pass++) {
      small = _dilate3x3(small);
    }

    // 3 passes of 3x3 box blur produce a silky-smooth lighting surface.
    for (var pass = 0; pass < 3; pass++) {
      small = _boxBlur3x3(small);
    }

    return small;
  }

  static img.Image _dilate3x3(img.Image src) {
    final w = src.width;
    final h = src.height;
    final out = img.Image(width: w, height: h);
    for (var y = 0; y < h; y++) {
      final yMin = math.max(0, y - 1);
      final yMax = math.min(h - 1, y + 1);
      for (var x = 0; x < w; x++) {
        final xMin = math.max(0, x - 1);
        final xMax = math.min(w - 1, x + 1);
        num maxR = 0;
        num maxG = 0;
        num maxB = 0;
        for (var ny = yMin; ny <= yMax; ny++) {
          for (var nx = xMin; nx <= xMax; nx++) {
            final p = src.getPixel(nx, ny);
            if (p.r > maxR) maxR = p.r;
            if (p.g > maxG) maxG = p.g;
            if (p.b > maxB) maxB = p.b;
          }
        }
        out.setPixelRgb(x, y, maxR, maxG, maxB);
      }
    }
    return out;
  }

  static img.Image _boxBlur3x3(img.Image src) {
    final w = src.width;
    final h = src.height;
    final out = img.Image(width: w, height: h);
    for (var y = 0; y < h; y++) {
      final yMin = math.max(0, y - 1);
      final yMax = math.min(h - 1, y + 1);
      for (var x = 0; x < w; x++) {
        final xMin = math.max(0, x - 1);
        final xMax = math.min(w - 1, x + 1);
        double sumR = 0;
        double sumG = 0;
        double sumB = 0;
        var count = 0;
        for (var ny = yMin; ny <= yMax; ny++) {
          for (var nx = xMin; nx <= xMax; nx++) {
            final p = src.getPixel(nx, ny);
            sumR += p.r;
            sumG += p.g;
            sumB += p.b;
            count++;
          }
        }
        out.setPixelRgb(
          x,
          y,
          (sumR / count).round(),
          (sumG / count).round(),
          (sumB / count).round(),
        );
      }
    }
    return out;
  }

  static double _bilerp(
    double v00,
    double v10,
    double v01,
    double v11,
    double fx,
    double fy,
  ) {
    final top = v00 + (v10 - v00) * fx;
    final bottom = v01 + (v11 - v01) * fx;
    return top + (bottom - top) * fy;
  }

  static int _documentCurve(
    double norm, {
    required double blackCeil,
    required double whiteFloor,
    required double gamma,
  }) {
    if (norm >= whiteFloor) return 255;
    if (norm <= blackCeil) return 0;
    final t = ((norm - blackCeil) / (whiteFloor - blackCeil)).clamp(0.0, 1.0);
    return (math.pow(t, gamma) * 255.0).round().clamp(0, 255);
  }
}
