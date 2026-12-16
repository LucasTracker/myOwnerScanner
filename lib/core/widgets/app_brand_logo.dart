import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

/// Minimalist document-with-scan-line logo mark from the Stitch design system.
class AppBrandLogo extends StatelessWidget {
  const AppBrandLogo({
    super.key,
    this.size = 80,
    this.borderRadius = AppRadii.xl,
  });

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Center(
        child: CustomPaint(
          size: Size.square(size * 0.55),
          painter: _BrandGlyphPainter(color: scheme.onPrimary),
        ),
      ),
    );
  }
}

class _BrandGlyphPainter extends CustomPainter {
  _BrandGlyphPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 36;
    final scaleY = size.height / 36;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * scaleX
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final docPath = Path()
      ..moveTo(9 * scaleX, 5 * scaleY)
      ..lineTo(21 * scaleX, 5 * scaleY)
      ..lineTo(27 * scaleX, 11 * scaleY)
      ..lineTo(27 * scaleX, 31 * scaleY)
      ..lineTo(9 * scaleX, 31 * scaleY)
      ..close();
    canvas.drawPath(docPath, stroke);

    final foldPath = Path()
      ..moveTo(21 * scaleX, 5 * scaleY)
      ..lineTo(21 * scaleX, 11 * scaleY)
      ..lineTo(27 * scaleX, 11 * scaleY);
    canvas.drawPath(foldPath, stroke);

    canvas.drawLine(
      Offset(6 * scaleX, 19 * scaleY),
      Offset(30 * scaleX, 19 * scaleY),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
